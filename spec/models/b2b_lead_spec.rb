require 'rails_helper'

RSpec.describe B2bLead, type: :model do
  describe 'validations' do
    it 'is valid with required attributes' do
      lead = build(:b2b_lead)
      allow(B2bLeadMailer).to receive_message_chain(:new_lead_notification, :deliver_later)
      expect(lead).to be_valid
    end

    it 'requires company_name' do
      lead = build(:b2b_lead, company_name: nil)
      expect(lead).not_to be_valid
      expect(lead.errors[:company_name]).to be_present
    end

    it 'requires contact_name' do
      lead = build(:b2b_lead, contact_name: nil)
      expect(lead).not_to be_valid
      expect(lead.errors[:contact_name]).to be_present
    end

    it 'requires email' do
      lead = build(:b2b_lead, email: nil)
      expect(lead).not_to be_valid
      expect(lead.errors[:email]).to be_present
    end

    it 'requires status to be valid' do
      lead = build(:b2b_lead, status: 'invalid')
      expect(lead).not_to be_valid
      expect(lead.errors[:status]).to be_present
    end
  end

  describe 'callbacks' do
    it 'attempts to send notification on create' do
      mailer = double('mailer', deliver_later: true)
      expect(B2bLeadMailer).to receive(:new_lead_notification).and_return(mailer)

      create(:b2b_lead)
    end
  end
end
