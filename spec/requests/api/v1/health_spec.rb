require 'rails_helper'

RSpec.describe 'API V1 Health', type: :request do
  it 'returns ok' do
    get api_v1_health_path
    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body)['status']).to eq('ok')
  end
end
