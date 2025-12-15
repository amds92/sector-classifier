require 'rails_helper'

RSpec.describe 'Admin::B2bLeads', type: :request do
  let(:admin) { create(:user, :admin) }

  before do
    sign_in admin
  end

  it 'renders index' do
    get admin_b2b_leads_path
    expect(response).to have_http_status(:ok)
  end
end
