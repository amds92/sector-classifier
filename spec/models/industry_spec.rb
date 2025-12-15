require 'rails_helper'

RSpec.describe Industry, type: :model do
  describe 'associations' do
    it { expect(described_class.reflect_on_association(:project_industries).macro).to eq(:has_many) }
    it { expect(described_class.reflect_on_association(:projects).macro).to eq(:has_many) }
    it { expect(described_class.reflect_on_association(:classification_requests).macro).to eq(:has_many) }
  end

  describe 'validations' do
    it 'is valid with required attributes' do
      industry = build(:industry)
      expect(industry).to be_valid
    end

    it 'requires name' do
      industry = build(:industry, name: nil)
      expect(industry).not_to be_valid
      expect(industry.errors[:name]).to be_present
    end

    it 'validates name uniqueness case-insensitively' do
      create(:industry, name: 'Plumbing')
      dupe = build(:industry, name: 'plumbing')
      expect(dupe).not_to be_valid
    end
  end

  describe 'callbacks' do
    it 'does not call embedding generator when embedding is present' do
      industry = build(:industry, embedding: [0.1])
      expect(Classifier::EmbeddingGenerator).not_to receive(:new)
      industry.save!
    end
  end
end
