# frozen_string_literal: true

class Api::V1::ClassificationsController < Api::V1::BaseController
  def create
    text = params[:text].to_s.strip
    candidate = classifier.classify(text)
    status = candidate.present? ? "ok" : "no_match"

    record = current_project.classification_requests.create!(
      api_key: current_api_key,
      industry: candidate&.industry,
      request_text: text,
      status: status,
      score: candidate&.score,
      meta_data: candidate ? { industry_id: candidate.industry.id } : {}
    )

    render json: {
      request_id: record.id,
      project_id: current_project.id,
      industry: candidate && serialize_industry(candidate.industry),
      score: candidate&.score
    }
  rescue => e
    current_project.classification_requests.create!(
      api_key: current_api_key,
      request_text: text,
      status: "error",
      meta_data: { error: e.message }
    )
    Rails.logger.error("[Classification] #{e.class}: #{e.message}")
    render json: { error: "classification failed" }, status: :internal_server_error
  end

  private

  def classifier
    industries = current_project.industries.presence || Industry.all
    @classifier ||= Classifier::SimpleClassifier.new(industries)
  end

  def serialize_industry(industry)
    super
  end
end
