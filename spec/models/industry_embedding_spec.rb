require 'rails_helper'

RSpec.describe IndustryEmbedding, type: :model do
  describe 'associations' do
    it { expect(described_class.reflect_on_association(:industry).macro).to eq(:belongs_to) }
  end

  describe '#as_indexed_json' do
    it 'returns a hash with expected keys' do
      record = build(:industry_embedding, term: 'x', industry_id: 123, industry_name: 'Name', category: 'Cat', embedding: [1.0])
      json = record.as_indexed_json
      expect(json).to include(:term, :industry_id, :industry_name, :category, :embedding)
    end
  end
end
