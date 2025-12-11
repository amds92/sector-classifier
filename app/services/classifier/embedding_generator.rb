# frozen_string_literal: true

module Classifier
  class EmbeddingGenerator
    DIM = 64

    def embed(text)
      vector = Array.new(DIM, 0.0)
      tokens(text).each do |token|
        idx = hash_token(token) % DIM
        vector[idx] += 1.0
      end
      normalize(vector)
    end

    private

    def tokens(text)
      ActiveSupport::Inflector.transliterate(text.to_s.downcase)
                               .gsub(/[^a-z0-9\s]/i, " ")
                               .split
                               .reject(&:blank?)
    end

    def hash_token(token)
      Zlib.crc32(token)
    end

    def normalize(vector)
      norm = Math.sqrt(vector.sum { |v| v * v })
      return vector if norm.zero?

      vector.map { |v| v / norm }
    end
  end
end
