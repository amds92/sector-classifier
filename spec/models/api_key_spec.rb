require 'rails_helper'

RSpec.describe ApiKey, type: :model do
  describe 'associations' do
    it { expect(described_class.reflect_on_association(:project).macro).to eq(:belongs_to) }
    it { expect(described_class.reflect_on_association(:classification_requests).macro).to eq(:has_many) }
  end

  describe 'validations' do
    it 'is valid with required attributes' do
      api_key = build(:api_key)
      expect(api_key).to be_valid
    end

    it 'requires status to be in allowed list' do
      api_key = build(:api_key, status: 'invalid')
      expect(api_key).not_to be_valid
      expect(api_key.errors[:status]).to be_present
    end

    it 'generates token and default status before validation' do
      api_key = build(:api_key, token: nil, status: nil)
      api_key.valid?
      expect(api_key.token).to be_present
      expect(api_key.status).to eq('active')
    end
  end

  describe '#expired?' do
    it 'returns false when expires_at is nil' do
      api_key = build(:api_key, expires_at: nil)
      expect(api_key.expired?).to eq(false)
    end

    it 'returns true when expires_at is in the past' do
      api_key = build(:api_key, expires_at: 1.day.ago)
      expect(api_key.expired?).to eq(true)
    end
  end
end
