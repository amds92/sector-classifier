# frozen_string_literal: true

require "net/http"
require "json"

class OllamaClient
  DEFAULT_MODEL = ENV.fetch("OLLAMA_MODEL", "mxbai-embed-large:latest")
  DEFAULT_URL = ENV.fetch("OLLAMA_URL", "http://localhost:11434")
  DEFAULT_CLASSIFY_MODEL = ENV.fetch("OLLAMA_CLASSIFY_MODEL", "phi3:medium-128k")

  def embed(text, model: DEFAULT_MODEL)
    uri = URI("#{DEFAULT_URL}/api/embeddings")
    body = { model: model, prompt: text }
    resp = Net::HTTP.post(uri, body.to_json, "Content-Type" => "application/json")
    parsed = JSON.parse(resp.body) rescue {}
    parsed["embedding"]
  rescue => e
    Rails.logger.error("[OllamaClient] #{e.class}: #{e.message}")
    nil
  end

  def classify(prompt, model: DEFAULT_CLASSIFY_MODEL)
    uri = URI("#{DEFAULT_URL}/api/generate")
    body = {
      model: model,
      prompt: prompt,
      stream: false,
      format: "json"
    }
    resp = Net::HTTP.post(uri, body.to_json, "Content-Type" => "application/json")
    parsed = JSON.parse(resp.body) rescue {}
    parsed["response"] || parsed["data"] || resp.body
  rescue => e
    Rails.logger.error("[OllamaClient] classify error: #{e.class} #{e.message}")
    nil
  end
end
