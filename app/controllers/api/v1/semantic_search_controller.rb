# frozen_string_literal: true

require Rails.root.join("lib/clients/ollama_client")

class Api::V1::SemanticSearchController < Api::V1::BaseController
  MIN_VECTOR_SCORE = ENV.fetch("SEMANTIC_MIN_VECTOR_SCORE", "0.82").to_f
  MIN_TEXT_SCORE   = ENV.fetch("SEMANTIC_MIN_TEXT_SCORE", "0.6").to_f

  def create
    # Check if async mode is requested
    if params[:async] == true || params[:async] == 'true'
      handle_async_request
    else
      handle_sync_request
    end
  end
  
  def handle_async_request
    items = params[:items]
    text = params[:text]
    
    # Create classification request record
    request = current_project.classification_requests.create!(
      api_key: current_api_key,
      request_text: (items || { text: text }).to_json,
      status: 'ok',
      job_status: 'queued'
    )
    
    # Enqueue or process via queue manager
    queue_manager = ProjectQueueManager.new
    result = queue_manager.enqueue_or_process(request)
    
    case result[:status]
    when :rejected
      render json: {
        error: 'Queue full',
        message: "Project queue is full (max: #{current_project.max_queue_size})",
        max_queue_size: current_project.max_queue_size
      }, status: :service_unavailable
      
    when :queued
      render json: {
        job_id: request.job_id,
        status: 'queued',
        message: 'Request queued for processing',
        queue_position: result[:position],
        status_url: api_v1_job_url(request.job_id)
      }, status: :accepted
      
    when :processing
      render json: {
        job_id: request.job_id,
        status: 'processing',
        message: 'Request is being processed',
        status_url: api_v1_job_url(request.job_id)
      }, status: :accepted
    end
  end
  
  def handle_sync_request
    items = params[:items]

    if items.is_a?(Array) && items.present?
      results = items.map { |item| run_pipeline_for_item(item) }
      render json: { results: results }
    else
      text = params[:text].to_s
      render json: run_pipeline_for_item({ question: text })
    end
  end

  private

  def run_pipeline_for_item(item)
    text = combine_text(item)
    classification = LeadClassifier.new.classify(text)
    log = log_classification(text, classification[:raw])

    sectors = classification[:sectors]
    if sectors.blank? && text.present?
      # Fallback: when classifier can't extract sectors, try to use full text
      # Split by sentence/phrase boundaries to detect multiple services
      sectors = extract_fallback_sectors(text, item)
    end
    return { sectors: [], matches: [] } if sectors.blank?

    results = sectors.map do |sector|
      sector_text = [sector[:sector_name], sector[:intent]].reject(&:blank?).join(" - ")
      match = match_by_direct_text(sector)
      vector = nil
      if match.nil? && sector_text.present?
        vector = ollama_embed(sector_text)
        if vector.present?
          match = search_via_elasticsearch(vector, log: log) || search_fallback(vector, log: log)
        end
      end
      match ||= search_by_text(sector_text, log: log)
      match = validate_match(sector, match, text, log)

      {
        sector_name: sector[:sector_name],
        intent: sector[:intent],
        confidence: sector[:confidence],
        match: match
      }
    end

    log&.update(response_payload: { results: results })
    results
  end

  def combine_text(item)
    texts = extract_text_fragments(item)
    texts.join(" | ")
  end

  def extract_fallback_sectors(text, item)
    # Try to detect if question is generic (like "Sonstiges")
    question = item.is_a?(Hash) ? item["question"] || item[:question] : nil
    answers = item.is_a?(Hash) ? item["answers"] || item[:answers] : nil
    
    # If question is very short/generic, focus on answers
    is_generic = question.to_s.strip.split(/\s+/).size <= 2
    
    if is_generic && answers.is_a?(Array) && answers.any?
      # Use the answers text for classification
      answers_text = answers.join(" ")
      
      # Try to split by common separators to detect multiple services
      service_phrases = answers_text.split(/\bund\b|,|\.|;/).map(&:strip).reject(&:blank?)
      
      if service_phrases.size > 1
        # Multiple services detected
        return service_phrases.first(3).map do |phrase|
          {
            sector_name: phrase.split(/\s+/).first(8).join(" "),
            intent: phrase,
            confidence: 0.5
          }
        end
      end
    end
    
    # Default fallback: use full text (up to 150 chars for sector_name)
    sector_name = text.length > 150 ? "#{text[0..147]}..." : text
    [{ sector_name: sector_name, intent: text, confidence: 0.3 }]
  end

  def extract_text_fragments(value)
    case value
    when ActionController::Parameters
      extract_text_fragments(value.to_unsafe_h)
    when Hash
      value.values.flat_map { |v| extract_text_fragments(v) }
    when Array
      value.flat_map { |v| extract_text_fragments(v) }
    else
      str = value.to_s.strip
      str.present? ? [str] : []
    end
  end

  def log_classification(text, raw_response)
    RequestClassificationLog.create!(
      project: current_project,
      api_key: current_api_key,
      request_text: text.to_s.presence || "(empty)",
      raw_response_json: raw_response || {},
      status: "ok"
    )
  rescue => e
    Rails.logger.warn("[SemanticSearch] classification log failure: #{e.message}")
    nil
  end

  def search_via_elasticsearch(query_vec, log: nil)
    return nil unless IndustryEmbedding.respond_to?(:__elasticsearch__)
    dim = embedding_dimension
    return nil if dim.nil? || query_vec.length != dim

    # Try knn search (ES 8)
    res = IndustryEmbedding.__elasticsearch__.client.search(
      index: IndustryEmbedding.index_name,
      body: {
        knn: {
          field: "embedding",
          query_vector: query_vec,
          k: 3,
          num_candidates: 50
        },
        _source: %w[industry_id industry_name category],
        size: 3
      }
    )
    hit = pick_allowed_hit(res.dig("hits", "hits"))
    if hit
      industry = find_allowed_industry(hit.dig("_source", "industry_id"))
      score = hit["_score"]
      if industry && vector_score_ok?(score)
        log_pipeline_step(log, :elasticsearch_knn, sector: nil, score: score, industry: industry.id)
        return { industry: serialize_industry(industry), score: score }
      end
    end

    # Fallback script_score (ES 7)
    res = IndustryEmbedding.search(
      query: {
        script_score: {
          query: { match_all: {} },
          script: {
            source: "cosineSimilarity(params.query_vector, 'embedding') + 1.0",
            params: { query_vector: query_vec }
          }
        }
      },
      size: 3
    )
    script_hit = pick_allowed_hit(res.response.dig("hits", "hits"))
    return nil unless script_hit

    industry = find_allowed_industry(script_hit.dig("_source", "industry_id"))
    score = script_hit["_score"]
    return nil unless industry && vector_score_ok?(score)

    { industry: serialize_industry(industry), score: score }
  rescue => e
    Rails.logger.error("[SemanticSearch] ES error: #{e.class} #{e.message}")
    nil
  end

  def search_fallback(query_vec, log: nil)
    embeddings = embeddings_scope
    dim = embedding_dimension
    return nil if embeddings.empty? || dim.nil? || query_vec.length != dim

    scored = embeddings.map do |ie|
      {
        industry: ie.industry,
        score: cosine(query_vec, Array(ie.embedding || []))
      }
    end

    best = scored.max_by { |h| h[:score] }
    return nil unless best&.dig(:industry)

    if allowed_industry?(best[:industry].id) && vector_score_ok?(best[:score])
      log_pipeline_step(log, :fallback_cosine, sector: nil, score: best[:score], industry: best[:industry].id)
      { industry: serialize_industry(best[:industry]), score: best[:score] }
    end
  end

  def search_by_text(text, log: nil)
    return nil if text.blank?

    clf = Classifier::SimpleClassifier.new(allowed_industries_list)
    candidate = clf.classify(text)
    return nil unless candidate

    score = normalize_text_score(candidate.score)
    return nil unless text_score_ok?(score)

    log_pipeline_step(log, :text_classifier, sector: text, score: score, industry: candidate.industry.id)
    { industry: serialize_industry(candidate.industry), score: score }
  end

  def validate_match(sector, match, request_text, log)
    return match if match.blank? || match[:industry].blank?

    result = match_validator.validate(
      sector_name: sector[:sector_name],
      sector_intent: sector[:intent],
      industry: match[:industry],
      request_text: request_text,
      score: match[:score]
    )

    append_validator_log(log, sector, match, result)

    return match if result[:valid]

    Rails.logger.info(
      "[SemanticSearch] validator rejected industry=#{match.dig(:industry, "name") || match.dig(:industry, :name)} " \
      "reason=#{result[:reason]} suggestions=#{Array(result[:suggestions]).join(', ')}"
    )
    retry_match_for(sector, suggestions: result[:suggestions], log: log) || match
  rescue => e
    Rails.logger.warn("[SemanticSearch] validator error: #{e.class} #{e.message}")
    match
  end

  def retry_match_for(sector, suggestions: [], log: nil)
    attempts = []
    attempts << sector.merge(intent: nil)
    Array(suggestions).each do |suggestion|
      next if suggestion.blank?
      attempts << sector.merge(sector_name: suggestion, intent: sector[:intent])
    end

    attempts.each do |candidate|
      next if candidate[:sector_name].blank?

      direct = match_by_direct_text(candidate)
      return direct if direct.present?

      text = candidate[:sector_name].to_s.strip
      text_match = search_by_text(text, log: log)
      return text_match if text_match.present?
    end

    nil
  end

  def log_pipeline_step(log, stage, data)
    return unless log
    steps = Array(log.pipeline_steps)
    steps << data.merge(stage: stage, timestamp: Time.current)
    log.update_column(:pipeline_steps, steps)
  end

  def append_validator_log(log, sector, match, result)
    return unless log
    logs = Array(log.validator_logs)
    logs << {
      sector: sector,
      industry: match[:industry],
      score: match[:score],
      result: result,
      timestamp: Time.current
    }
    log.update_column(:validator_logs, logs)
  end

  def embedding_dimension
    @embedding_dimension ||= IndustryEmbedding.limit(1).pluck(:embedding).first&.length
  end

  def ollama_embed(text)
    client = ::OllamaClient.new
    emb = client.embed(text)
    raise "Embedding service returned nil" if emb.nil?
    emb
  rescue => e
    Rails.logger.error("[SemanticSearch] embed failed: #{e.class} #{e.message}")
    []
  end

  def pick_allowed_hit(hits)
    return nil unless hits.present?
    return hits.first unless restrict_to_project_industries?

    allowed_ids = allowed_industry_ids
    hits.find do |hit|
      industry_id = hit.dig("_source", "industry_id")
      industry_id.present? && allowed_ids.include?(industry_id.to_i)
    end
  end

  def find_allowed_industry(id)
    return nil if id.blank?
    allowed_industries_scope.find_by(id: id)
  end

  def allowed_industry?(id)
    return true unless restrict_to_project_industries?
    allowed_industry_ids.include?(id)
  end

  def restrict_to_project_industries?
    return @restrict_to_project_industries unless @restrict_to_project_industries.nil?
    @restrict_to_project_industries = current_project.industries.exists?
  end

  def allowed_industries
    @allowed_industries ||= begin
      scope = current_project.industries
      scope.exists? ? scope : Industry.all
    end
  end

  def allowed_industry_ids
    @allowed_industry_ids ||= restrict_to_project_industries? ? current_project.industries.ids : []
  end

  def allowed_industries_scope
    @allowed_industries_scope ||= begin
      if restrict_to_project_industries?
        current_project.industries
      else
        Industry.all
      end
    end
  end

  def allowed_industries_list
    @allowed_industries_list ||= allowed_industries_scope.to_a
  end

  def embeddings_scope
    return IndustryEmbedding.all unless restrict_to_project_industries?
    IndustryEmbedding.where(industry_id: allowed_industry_ids)
  end

  def match_by_direct_text(sector)
    industry = find_direct_industry_match(sector[:sector_name], sector[:intent])
    return nil unless industry

    { industry: serialize_industry(industry), score: 1.0 }
  end

  def find_direct_industry_match(name, intent)
    terms = match_terms_for(name, intent)
    return nil if terms.empty?

    terms.each do |term|
      match = allowed_industries_scope.where("LOWER(name) = ?", term).first
      return match if match
    end

    terms.each do |term|
      match = allowed_industries_scope.where("LOWER(code) = ?", term).first
      return match if match
    end

    terms.each do |term|
      match = allowed_industries_scope.where("LOWER(external_id) = ?", term).first
      return match if match
    end

    terms.each do |term|
      match = find_by_search_term(term)
      return match if match
    end

    terms.each do |term|
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(term)}%"
      match = allowed_industries_scope.where("LOWER(name) LIKE ?", pattern).first
      return match if match
    end

    nil
  end

  def match_terms_for(name, intent)
    [name, intent].compact.flat_map do |value|
      segments = value.to_s.split(/[\-|\/]+/)
      [value, sectors_without_noise(segments)].flatten
    end.map { |v| normalize_term(v) }.reject(&:blank?)
  end

  def find_by_search_term(term)
    return nil if term.blank?

    allowed_industries_scope
      .where("search_terms @> ?::jsonb", [term].to_json)
      .or(
        allowed_industries_scope.where(
          "EXISTS (SELECT 1 FROM jsonb_array_elements_text(search_terms) elem WHERE LOWER(elem) = ?)",
          term
        )
      )
      .first
  end

  def sectors_without_noise(segments)
    segments.map { |seg| seg.to_s.strip }.reject(&:blank?)
  end

  def normalize_term(value)
    ActiveSupport::Inflector.transliterate(value.to_s.downcase.strip)
  end

  def match_validator
    @match_validator ||= MatchValidator.new
  end

  def min_vector_score
    MIN_VECTOR_SCORE
  end

  def vector_score_ok?(score)
    return false if score.nil?
    score.to_f >= min_vector_score
  end

  def normalize_text_score(score)
    return 0.0 if score.nil?
    (score.to_f / Classifier::SimpleClassifier::MAX_SCORE).clamp(0.0, 1.0)
  end

  def text_score_ok?(score)
    score.to_f >= MIN_TEXT_SCORE
  end

  def cosine(a, b)
    return 0.0 if a.empty? || b.empty?
    len = [a.length, b.length].min
    dot = (0...len).sum { |i| a[i].to_f * b[i].to_f }
    norm_a = Math.sqrt(a.sum { |x| x.to_f**2 })
    norm_b = Math.sqrt(b.sum { |x| x.to_f**2 })
    return 0.0 if norm_a.zero? || norm_b.zero?

    dot / (norm_a * norm_b)
  end
end
