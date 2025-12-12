class WebhookRetryJob
  include Sidekiq::Job
  
  sidekiq_options queue: :low, retry: false # Manual retry logic
  
  def perform(classification_request_id)
    request = ClassificationRequest.find(classification_request_id)
    
    Rails.logger.info "=== WebhookRetryJob: Retrying webhook for request #{request.id}"
    
    # Get the result from meta_data
    result_payload = request.meta_data
    
    # Attempt delivery
    WebhookDeliveryService.new.deliver(request, result_payload)
  end
end
