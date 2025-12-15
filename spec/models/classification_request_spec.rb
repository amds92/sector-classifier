require 'rails_helper'

RSpec.describe ClassificationRequest, type: :model do
  describe 'associations' do
    it { expect(described_class.reflect_on_association(:project).macro).to eq(:belongs_to) }
    it { expect(described_class.reflect_on_association(:api_key).macro).to eq(:belongs_to) }
    it { expect(described_class.reflect_on_association(:industry).macro).to eq(:belongs_to) }
  end

  describe 'validations' do
    it 'is valid with required attributes' do
      req = build(:classification_request)
      expect(req).to be_valid
    end

    it 'requires request_text' do
      req = build(:classification_request, request_text: nil)
      expect(req).not_to be_valid
      expect(req.errors[:request_text]).to be_present
    end

    it 'requires job_status to be valid' do
      req = build(:classification_request, job_status: 'invalid')
      expect(req).not_to be_valid
      expect(req.errors[:job_status]).to be_present
    end
  end

  describe 'job helpers' do
    it 'identifies queued state' do
      req = build(:classification_request, job_status: 'queued', job_id: SecureRandom.uuid)
      expect(req.queued?).to eq(true)
      expect(req.pending?).to eq(true)
    end

    it 'identifies completed state' do
      req = build(:classification_request, job_status: 'completed', job_id: SecureRandom.uuid)
      expect(req.completed?).to eq(true)
      expect(req.pending?).to eq(false)
    end

    it 'identifies failed state' do
      req = build(:classification_request, job_status: 'failed', job_id: SecureRandom.uuid)
      expect(req.failed?).to eq(true)
    end
  end

  describe 'webhook helpers' do
    it 'reports webhook delivered when delivered_at present' do
      req = build(:classification_request, webhook_delivered_at: Time.current)
      expect(req.webhook_delivered?).to eq(true)
    end

    it 'reports webhook failed when error present and not delivered' do
      req = build(:classification_request, webhook_delivered_at: nil, webhook_error: 'Timeout')
      expect(req.webhook_failed?).to eq(true)
    end
  end

  describe 'callbacks' do
    it 'generates job_id for async requests on create' do
      req = build(:classification_request, job_status: 'queued', job_id: nil)
      req.save!
      expect(req.job_id).to be_present
    end
  end
end
