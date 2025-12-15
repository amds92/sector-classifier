require 'rails_helper'

RSpec.describe 'API V1 Classifications', type: :request do
  let(:project) { create(:project) }
  let(:api_key) { create(:api_key, project: project) }

  it 'returns unauthorized without api key' do
    post api_v1_classify_path, params: { text: 'hello' }, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it 'creates classification request (no_match) when classifier returns nil' do
    allow_any_instance_of(Classifier::SimpleClassifier).to receive(:classify).and_return(nil)

    post api_v1_classify_path, params: { text: 'hello' }, headers: { 'X-Api-Key' => api_key.token }, as: :json

    expect(response).to have_http_status(:ok)
    expect(ClassificationRequest.count).to be >= 1
  end

  it 'returns 500 when classifier raises' do
    allow_any_instance_of(Classifier::SimpleClassifier).to receive(:classify).and_raise(StandardError.new('boom'))

    post api_v1_classify_path, params: { text: 'hello' }, headers: { 'X-Api-Key' => api_key.token }, as: :json

    expect(response).to have_http_status(:internal_server_error)
  end
end
