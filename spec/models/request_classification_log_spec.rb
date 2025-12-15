require 'rails_helper'

RSpec.describe RequestClassificationLog, type: :model do
  describe 'associations' do
    it { expect(described_class.reflect_on_association(:project).macro).to eq(:belongs_to) }
    it { expect(described_class.reflect_on_association(:api_key).macro).to eq(:belongs_to) }
  end

  describe 'validations' do
    it 'is valid with required attributes' do
      log = build(:request_classification_log)
      expect(log).to be_valid
    end

    it 'requires request_text' do
      log = build(:request_classification_log, request_text: nil)
      expect(log).not_to be_valid
      expect(log.errors[:request_text]).to be_present
    end
  end
end
