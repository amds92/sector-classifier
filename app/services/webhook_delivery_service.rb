require 'httparty'

class WebhookDeliveryService
  include HTTParty
  
  MAX_RETRIES = 3
  RETRY_DELAYS = [1, 5, 25] # Exponential backoff in seconds
  TIMEOUT = 10 # seconds
  
  def initialize
    @logger = Rails.logger
  end
  
  # Deliver webhook with payload
  def deliver(classification_request, result_payload)
    project = classification_request.project
    
    unless project.webhook_enabled? && project.webhook_url.present?
      @logger.info "=== WebhookDelivery: Skipped for request #{classification_request.id} (webhook not configured)"
      return { success: false, reason: 'webhook_not_configured' }
    end
    
    payload = build_payload(classification_request, result_payload)
    signature = generate_signature(payload, project.webhook_secret)
    
    attempt = classification_request.retry_count + 1
    
    begin
      @logger.info "=== WebhookDelivery: Attempt #{attempt}/#{MAX_RETRIES} for request #{classification_request.id}"
      @logger.info "=== WebhookDelivery: URL: #{project.webhook_url}"
      
      response = self.class.post(
        project.webhook_url,
        body: payload.to_json,
        headers: {
          'Content-Type' => 'application/json',
          'X-Webhook-Signature' => signature,
          'X-Job-ID' => classification_request.job_id,
          'X-Project-ID' => project.id.to_s,
          'User-Agent' => 'SectorClassifier-Webhook/1.0'
        },
        timeout: TIMEOUT
      )
      
      if response.success?
        @logger.info "=== WebhookDelivery: Success for request #{classification_request.id}"
        
        classification_request.update!(
          webhook_delivered_at: Time.current,
          webhook_response_code: response.code,
          webhook_error: nil
        )
        
        { success: true, status_code: response.code }
      else
        handle_failure(classification_request, response.code, "HTTP #{response.code}: #{response.body}")
      end
      
    rescue Net::OpenTimeout, Net::ReadTimeout => e
      handle_failure(classification_request, nil, "Timeout: #{e.message}")
      
    rescue StandardError => e
      handle_failure(classification_request, nil, "Error: #{e.message}")
    end
  end
  
  private
  
  def build_payload(classification_request, result_payload)
    {
      job_id: classification_request.job_id,
      project_id: classification_request.project_id,
      status: classification_request.job_status,
      request_text: classification_request.request_text,
      result: result_payload,
      created_at: classification_request.created_at.iso8601,
      started_at: classification_request.started_at&.iso8601,
      completed_at: classification_request.completed_at&.iso8601,
      processing_time_ms: calculate_processing_time(classification_request),
      timestamp: Time.current.iso8601
    }
  end
  
  def calculate_processing_time(request)
    return nil unless request.started_at && request.completed_at
    ((request.completed_at - request.started_at) * 1000).round
  end
  
  def generate_signature(payload, secret)
    return '' if secret.blank?
    
    data = payload.to_json
    OpenSSL::HMAC.hexdigest('SHA256', secret, data)
  end
  
  def handle_failure(classification_request, status_code, error_message)
    @logger.error "=== WebhookDelivery: Failed for request #{classification_request.id}: #{error_message}"
    
    classification_request.update!(
      webhook_response_code: status_code,
      webhook_error: error_message,
      retry_count: classification_request.retry_count + 1
    )
    
    # Schedule retry if under max retries
    if classification_request.retry_count < MAX_RETRIES
      delay = RETRY_DELAYS[classification_request.retry_count - 1] || RETRY_DELAYS.last
      
      @logger.info "=== WebhookDelivery: Scheduling retry in #{delay}s for request #{classification_request.id}"
      
      WebhookRetryJob.perform_in(delay.seconds, classification_request.id)
      
      { success: false, retry_scheduled: true, retry_in: delay }
    else
      @logger.error "=== WebhookDelivery: Max retries reached for request #{classification_request.id}"
      
      { success: false, max_retries_reached: true }
    end
  end
end
