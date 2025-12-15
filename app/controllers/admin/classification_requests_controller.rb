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

    if params[:job_status].present?
      requests_scope = requests_scope.where(job_status: params[:job_status])
    end

    @request_stats = build_request_stats(requests_scope)
    @job_stats = build_job_stats(requests_scope)
    @semantic_stats = build_semantic_stats(logs_scope)

    @requests = requests_scope.order(created_at: :desc).limit(200)
    @waiting_requests = requests_scope.where(job_status: 'queued').where(started_at: nil).order(:created_at).limit(200)
    @running_requests = requests_scope.where(job_status: 'processing').order(started_at: :asc).limit(200)
    @logs = logs_scope.order(created_at: :desc).limit(120)
  end

  def retry_processing
    request = ClassificationRequest.find(params[:id])

    unless request.job_status == 'failed'
      redirect_to admin_classification_requests_path, alert: 'Only failed requests can be retried.'
      return
    end

    request.update!(
      job_status: 'queued',
      started_at: nil,
      completed_at: nil,
      webhook_delivered_at: nil,
      webhook_response_code: nil,
      webhook_error: nil,
      meta_data: (request.meta_data || {}).merge('retried_at' => Time.current.iso8601)
    )

    ProjectQueueManager.new.enqueue_or_process(request)

    redirect_to admin_classification_requests_path(project_id: request.project_id), notice: 'Retry scheduled.'
  end

  def redeliver_webhook
    request = ClassificationRequest.find(params[:id])

    unless request.job_status == 'completed'
      redirect_to admin_classification_requests_path, alert: 'Only completed requests can re-deliver webhooks.'
      return
    end

    unless request.project.webhook_enabled? && request.project.webhook_url.present?
      redirect_to admin_classification_requests_path, alert: 'Webhook is not configured for this project.'
      return
    end

    payload = request.meta_data || {}
    WebhookDeliveryService.new.deliver(request, payload)

    redirect_to admin_classification_requests_path(project_id: request.project_id), notice: 'Webhook delivery triggered.'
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

  def build_job_stats(scope)
    {
      total: scope.count,
      sync: scope.where(job_status: 'sync').count,
      queued: scope.where(job_status: 'queued').count,
      processing: scope.where(job_status: 'processing').count,
      completed: scope.where(job_status: 'completed').count,
      failed: scope.where(job_status: 'failed').count,
      rejected: scope.where(job_status: 'rejected').count,
      waiting: scope.where(job_status: 'queued', started_at: nil).count,
      webhook_failed: scope.where(job_status: 'completed').where.not(webhook_error: [nil, '']).count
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
