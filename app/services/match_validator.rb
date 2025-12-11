# frozen_string_literal: true

class MatchValidator
  PROMPT = <<~PROMPT.freeze
    You are an expert reviewer for industry classifications.
    Task: decide if a proposed industry actually fulfills a requested sector.
    Always consider:
      - original lead text (possibly DE/PT/EN)
      - extracted sector name + intent
      - matched industry name/code/category/description

    Rules:
    1. Respond ONLY with compact JSON following this schema:
       {
         "valid": true|false,
         "reason": "short explanation (<=20 words)",
         "suggestedSectorNames": ["optional", "alternative", ...]
       }
    2. valid = true ONLY when the industry clearly provides the requested service.
    3. When invalid, include 1-3 alternative sector names that better describe the request (in the same language if possible).
    4. If valid but you have a better precise label, you MAY still include suggestedSectorNames.
  PROMPT

  def initialize(client: ::OllamaClient.new)
    @client = client
  end

  def validate(sector_name:, sector_intent:, industry:, request_text:, score: nil)
    return { valid: true, reason: "no_match", suggestions: [] } if industry.blank?

    prompt = build_prompt(
      sector_name: sector_name,
      sector_intent: sector_intent,
      industry: industry,
      request_text: request_text,
      score: score
    )

    raw = @client.classify(prompt)
    parsed = parse_json(raw)
    {
      valid: parsed.fetch("valid", true),
      reason: parsed["reason"],
      suggestions: extract_suggestions(parsed),
      raw: raw
    }
  rescue => e
    Rails.logger.warn("[MatchValidator] #{e.class}: #{e.message}")
    { valid: true, reason: "validator_error", suggestions: [] }
  end

  private

  def build_prompt(sector_name:, sector_intent:, industry:, request_text:, score:)
    <<~PROMPT
      #{PROMPT}

      Lead text:
      "#{request_text}"

      Sector extracted:
      - Name: #{sector_name}
      - Intent: #{sector_intent}

      Proposed industry:
      - Name: #{industry["name"] || industry[:name]}
      - Code: #{industry["code"] || industry[:code]}
      - Category: #{industry["category"] || industry[:category]}
      - Description: #{industry["description"] || industry[:description]}
      - Score: #{score}

      Decide if the proposed industry actually fulfills the sector request.
      JSON response:
      {
        "valid": true/false,
        "reason": "...",
        "suggestedSectorName": "..."
      }
    PROMPT
  end

  def parse_json(raw)
    JSON.parse(raw)
  rescue JSON::ParserError
    {}
  end

  def extract_suggestions(parsed)
    suggestions = parsed["suggestedSectorNames"] || parsed["suggestedSectorName"] || parsed["suggestions"]
    Array(suggestions).map { |s| s.to_s.strip }.reject(&:blank?).uniq.first(3)
  end
end
