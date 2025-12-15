require 'rails_helper'

RSpec.describe 'B2bLeads', type: :request do
  it 'creates lead' do
    allow(B2bLeadMailer).to receive_message_chain(:new_lead_notification, :deliver_later)

    post b2b_leads_path, params: {
      b2b_lead: {
        company_name: 'ACME',
        contact_name: 'John',
        email: 'john@acme.com',
        phone: '+49 1',
        industry: 'Tech',
        company_size: '11-50',
        message: 'Hi'
      }
    }, as: :json

    expect(response).to have_http_status(:created)
    expect(JSON.parse(response.body)['success']).to eq(true)
  end

  it 'returns errors for invalid lead' do
    post b2b_leads_path, params: { b2b_lead: { company_name: '' } }, as: :json
    expect(response).to have_http_status(:unprocessable_entity)
  end
end
