# frozen_string_literal: true

class Api::V1::JobsController < Api::V1::BaseController
  # GET /api/v1/jobs/:job_id
  def show
    job_id = params[:id]
    
    request = ClassificationRequest.find_by(job_id: job_id)
    
    if request.nil?
      render json: { error: 'Job not found' }, status: :not_found
      return
    end
    
    # Check authorization - ensure it's the same project
    unless request.project_id == current_project.id
      render json: { error: 'Unauthorized' }, status: :forbidden
      return
    end
    
    response_data = {
      job_id: request.job_id,
      status: request.job_status,
      created_at: request.created_at.iso8601,
      started_at: request.started_at&.iso8601,
      completed_at: request.completed_at&.iso8601,
      processing_time_ms: request.processing_duration_ms
    }
    
    # Include results if completed
    if request.completed?
      response_data[:result] = request.meta_data
      response_data[:webhook_delivered] = request.webhook_delivered?
    elsif request.failed?
      response_data[:error] = request.meta_data&.dig('error') || 'Processing failed'
    elsif request.queued?
      # Include queue position
      queue_position = current_project.queued_requests.where('created_at < ?', request.created_at).count + 1
      response_data[:queue_position] = queue_position
    end
    
    render json: response_data
  end
end
