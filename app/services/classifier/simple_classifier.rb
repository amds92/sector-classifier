# frozen_string_literal: true

module Classifier
  class SimpleClassifier
    Candidate = Struct.new(:industry, :score)
    MAX_SCORE = 5.0

    def initialize(industries)
      @industries = Array(industries)
    end

    def classify(text)
      return nil if text.blank? || @industries.empty?

      normalized = normalize(text)
      scores = @industries.map do |industry|
        Candidate.new(industry, score_for(normalized, industry))
      end

      scores.sort_by { |c| -c.score }.first
    end

    private

    def normalize(text)
      ActiveSupport::Inflector.transliterate(text.to_s.downcase)
    end

    def score_for(normalized_text, industry)
      name = normalize(industry.name)
      code = normalize(industry.code.to_s)
      score = 0
      score += 3 if normalized_text.include?(name)
      score += 1 if token_match?(normalized_text, name)
      score += 1 if code.present? && normalized_text.include?(code)
      score
    end

    def token_match?(normalized_text, name)
      name.split.any? { |token| normalized_text.include?(token) }
    end
  end
end
