# frozen_string_literal: true

class Admin::ClassificationRequestsController < Admin::BaseController
  def index
    @projects = Project.order(:name)
    requests_scope = ClassificationRequest.includes(:project, :industry)
    logs_scope = RequestClassificationLog.includes(:project)

    if params[:project_id].present?
      requests_scope = requests_scope.where(project_id: params[:project_id])
      logs_scope = logs_scope.where(project_id: params[:project_id])
    end

    @request_stats = build_request_stats(requests_scope)
    @semantic_stats = build_semantic_stats(logs_scope)

    @requests = requests_scope.order(created_at: :desc).limit(200)
    @logs = logs_scope.order(created_at: :desc).limit(120)
  end

  private

  def build_request_stats(scope)
    total = scope.count
    ok_count = scope.where(status: "ok").count
    recent = scope.where("classification_requests.created_at >= ?", 24.hours.ago).count
    avg_score = scope.average(:score)

    {
      total: total,
      ok_rate: total.positive? ? ((ok_count.to_f / total) * 100).round(1) : 0,
      recent: recent,
      avg_score: avg_score ? avg_score.round(3) : nil
    }
  end

  def build_semantic_stats(scope)
    total = scope.count
    with_validators = scope.where("jsonb_array_length(validator_logs) > 0").count
    unmatched = scope.where("response_payload -> 'results' @> ?", [{ match: nil }].to_json).count

    {
      total: total,
      validator_activity: with_validators,
      unmatched: unmatched
    }
  end
end
