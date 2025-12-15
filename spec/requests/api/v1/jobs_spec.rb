require 'rails_helper'

RSpec.describe 'API V1 Jobs', type: :request do
  let(:project) { create(:project) }
  let(:api_key) { create(:api_key, project: project) }

  it 'returns 404 when job not found' do
    get api_v1_job_path('missing'), headers: { 'X-Api-Key' => api_key.token }
    expect(response).to have_http_status(:not_found)
  end

  it 'returns job status for same project' do
    req = create(:classification_request, :async_queued, project: project, api_key: api_key)

    get api_v1_job_path(req.job_id), headers: { 'X-Api-Key' => api_key.token }
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body['job_id']).to eq(req.job_id)
    expect(body['status']).to eq('queued')
  end

  it 'returns forbidden for different project' do
    other_project = create(:project)
    other_api_key = create(:api_key, project: other_project)
    req = create(:classification_request, :async_queued, project: project, api_key: api_key)

    get api_v1_job_path(req.job_id), headers: { 'X-Api-Key' => other_api_key.token }
    expect(response).to have_http_status(:forbidden)
  end
end
