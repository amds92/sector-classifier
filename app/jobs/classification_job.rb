class ClassificationJob
  include Sidekiq::Job
  
  sidekiq_options queue: :default, retry: 3
  
  def perform(classification_request_id)
    request = ClassificationRequest.find(classification_request_id)
    project = request.project
    
    Rails.logger.info "=== ClassificationJob: Starting job for request #{request.id}"
    
    begin
      # Update status to processing
      request.update!(
        job_status: 'processing',
        started_at: Time.current
      )
      
      # Execute classification pipeline
      result = execute_classification(request)
      
      # Save result
      request.update!(
        job_status: 'completed',
        completed_at: Time.current,
        status: result[:status] || 'ok',
        meta_data: result
      )
      
      # Deliver webhook if configured
      if project.webhook_enabled? && project.webhook_url.present?
        WebhookDeliveryService.new.deliver(request, result)
      end
      
      Rails.logger.info "=== ClassificationJob: Completed successfully for request #{request.id}"
      
    rescue => e
      Rails.logger.error "=== ClassificationJob: Failed for request #{request.id}: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
      
      request.update!(
        job_status: 'failed',
        completed_at: Time.current,
        status: 'error',
        meta_data: { error: e.message, backtrace: e.backtrace.first(5) }
      )
      
      raise # Re-raise for Sidekiq retry logic
      
    ensure
      # Always release project slot and process next in queue
      ProjectQueueManager.new.release_slot_and_process_next(project)
    end
  end
  
  private
  
  def execute_classification(request)
    # Use existing semantic search logic from controller
    # Parse request_text as JSON (items array)
    items = JSON.parse(request.request_text)
    
    results = items.map do |item|
      process_single_item(item, request)
    end
    
    {
      results: results,
      timestamp: Time.current.iso8601,
      processing_time: Time.current - request.started_at
    }
  rescue JSON::ParserError
    # Fallback: treat as single text item
    result = process_single_text(request.request_text, request)
    {
      results: [result],
      timestamp: Time.current.iso8601,
      processing_time: Time.current - request.started_at
    }
  end
  
  def process_single_item(item, request)
    question = item['question'] || ''
    answers = item['answers'] || []
    
    # Combine question and answers
    text = [question, *answers].join(' ')
    
    # Use LeadClassifier to extract sectors
    classifier = LeadClassifier.new
    sectors = classifier.classify(text)
    
    # For each sector, find best match
    matches = sectors.map do |sector|
      find_best_match(sector, text, request)
    end
    
    {
      question: question,
      answers: answers,
      sectors: sectors,
      matches: matches.compact
    }
  end
  
  def process_single_text(text, request)
    classifier = LeadClassifier.new
    sectors = classifier.classify(text)
    
    matches = sectors.map do |sector|
      find_best_match(sector, text, request)
    end
    
    {
      text: text,
      sectors: sectors,
      matches: matches.compact
    }
  end
  
  def find_best_match(sector, original_text, request)
    # Try direct match first
    direct_match = match_by_direct_text(sector[:sector_name])
    return format_match(direct_match, 1.0, sector, 'direct') if direct_match
    
    # Try vector search
    vector_match = search_via_elasticsearch(sector[:sector_name], request.project)
    if vector_match && vector_match[:score] >= 0.82
      # Validate match
      validated = validate_match(vector_match, sector, original_text)
      return validated if validated
    end
    
    # Fallback to text search
    text_match = search_fallback(sector[:sector_name], request.project)
    if text_match && text_match[:score] >= 0.6
      validated = validate_match(text_match, sector, original_text)
      return validated if validated
    end
    
    # No match found
    { sector: sector, match: nil, reason: 'no_match_found' }
  end
  
  def match_by_direct_text(sector_name)
    Industry.where('name ILIKE ?', sector_name).first
  end
  
  def search_via_elasticsearch(query, project)
    # Generate embedding
    embedding = generate_embedding(query)
    return nil unless embedding
    
    # KNN search in Elasticsearch
    response = Industry.__elasticsearch__.search(
      query: {
        script_score: {
          query: { match_all: {} },
          script: {
            source: "cosineSimilarity(params.query_vector, 'embedding') + 1.0",
            params: { query_vector: embedding }
          }
        }
      },
      size: 1
    )
    
    return nil if response.results.empty?
    
    result = response.results.first
    score = (result._score - 1.0) # Remove the +1.0 offset
    
    { industry: result, score: score } if score >= 0.82
  rescue => e
    Rails.logger.error "Elasticsearch search failed: #{e.message}"
    nil
  end
  
  def search_fallback(query, project)
    # PostgreSQL full-text search fallback
    results = Industry.where("name ILIKE ?", "%#{query}%").limit(1)
    return nil if results.empty?
    
    { industry: results.first, score: 0.7 }
  end
  
  def validate_match(match_result, sector, original_text)
    validator = MatchValidator.new
    
    validation = validator.validate(
      sector_name: sector[:sector_name],
      industry_name: match_result[:industry].name,
      industry_category: match_result[:industry].category,
      original_text: original_text,
      score: match_result[:score]
    )
    
    if validation[:valid]
      format_match(match_result[:industry], match_result[:score], sector, 'validated')
    else
      # Try suggestions if validator provided alternatives
      if validation[:suggestions]&.any?
        retry_match = try_suggestions(validation[:suggestions], original_text)
        return retry_match if retry_match
      end
      
      { sector: sector, match: nil, reason: validation[:reason] }
    end
  end
  
  def try_suggestions(suggestions, original_text)
    suggestions.first(3).each do |suggestion|
      match = match_by_direct_text(suggestion)
      return format_match(match, 0.9, { sector_name: suggestion }, 'suggestion') if match
    end
    nil
  end
  
  def format_match(industry, score, sector, method)
    {
      sector: sector,
      match: {
        id: industry.id,
        name: industry.name,
        code: industry.code,
        category: industry.category,
        score: score,
        method: method
      }
    }
  end
  
  def generate_embedding(text)
    OllamaService.new.generate_embedding(text)
  rescue => e
    Rails.logger.error "Embedding generation failed: #{e.message}"
    nil
  end
end
