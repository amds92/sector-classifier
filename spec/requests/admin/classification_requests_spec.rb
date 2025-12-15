require 'rails_helper'

RSpec.describe 'Admin::ClassificationRequests', type: :request do
  let(:admin) { create(:user, :admin) }

  before do
    sign_in admin
  end

  describe 'GET /admin/classification_requests' do
    it 'renders index' do
      get admin_classification_requests_path
      expect(response).to have_http_status(:ok)
    end

    it 'filters by job_status' do
      create(:classification_request, :failed)
      create(:classification_request, :completed)

      get admin_classification_requests_path(job_status: 'failed')
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'POST /admin/classification_requests/:id/retry_processing' do
    it 'retries a failed request' do
      req = create(:classification_request, :failed)

      allow_any_instance_of(ProjectQueueManager).to receive(:enqueue_or_process).and_return({ status: :queued })

      post retry_processing_admin_classification_request_path(req)
      expect(response).to have_http_status(:found)
      expect(req.reload.job_status).to eq('queued')
    end

    it 'rejects retry for non-failed request' do
      req = create(:classification_request, :completed)

      post retry_processing_admin_classification_request_path(req)
      expect(response).to have_http_status(:found)
      expect(req.reload.job_status).to eq('completed')
    end
  end

  describe 'POST /admin/classification_requests/:id/redeliver_webhook' do
    it 'triggers webhook redelivery for completed request with webhook configured' do
      project = create(:project, :with_webhook)
      api_key = create(:api_key, project: project)
      req = create(:classification_request, :completed, project: project, api_key: api_key, webhook_error: 'Timeout')

      expect_any_instance_of(WebhookDeliveryService).to receive(:deliver)

      post redeliver_webhook_admin_classification_request_path(req)
      expect(response).to have_http_status(:found)
    end

    it 'rejects redelivery for non-completed request' do
      req = create(:classification_request, :failed)

      post redeliver_webhook_admin_classification_request_path(req)
      expect(response).to have_http_status(:found)
    end
  end
end
