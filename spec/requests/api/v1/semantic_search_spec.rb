require 'rails_helper'

RSpec.describe 'API V1 SemanticSearch', type: :request do
  let(:project) { create(:project) }
  let(:api_key) { create(:api_key, project: project) }

  it 'returns unauthorized without api key' do
    post api_v1_semantic_search_path, params: { text: 'hello' }, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it 'accepts async request and returns job_id' do
    allow_any_instance_of(ProjectQueueManager).to receive(:enqueue_or_process).and_return({ status: :queued, position: 1 })

    post api_v1_semantic_search_path, params: { async: true, text: 'hello' }, headers: { 'X-Api-Key' => api_key.token }, as: :json

    expect(response).to have_http_status(:accepted)
    body = JSON.parse(response.body)
    expect(body['job_id']).to be_present
    expect(body['status']).to eq('queued')
  end

  it 'returns service unavailable when queue full' do
    allow_any_instance_of(ProjectQueueManager).to receive(:enqueue_or_process).and_return({ status: :rejected })

    post api_v1_semantic_search_path, params: { async: true, text: 'hello' }, headers: { 'X-Api-Key' => api_key.token }, as: :json

    expect(response).to have_http_status(:service_unavailable)
  end
end
