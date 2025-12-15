require 'rails_helper'

RSpec.describe Project, type: :model do
  describe 'associations' do
    it { expect(described_class.reflect_on_association(:api_keys).macro).to eq(:has_many) }
    it { expect(described_class.reflect_on_association(:industries).macro).to eq(:has_many) }
    it { expect(described_class.reflect_on_association(:classification_requests).macro).to eq(:has_many) }
  end

  describe 'validations' do
    it 'is valid with required attributes' do
      project = build(:project)
      expect(project).to be_valid
    end

    it 'requires unique name case-insensitively' do
      create(:project, name: 'Prod')
      dupe = build(:project, name: 'prod')
      expect(dupe).not_to be_valid
    end

    it 'validates max_queue_size within 1..50' do
      project = build(:project, max_queue_size: 51)
      expect(project).not_to be_valid
      expect(project.errors[:max_queue_size]).to be_present
    end

    it 'validates webhook_url format when present' do
      project = build(:project, webhook_url: 'not-a-url')
      expect(project).not_to be_valid
      expect(project.errors[:webhook_url]).to be_present
    end
  end

  describe 'callbacks' do
    it 'sets default max_queue_size on create when nil' do
      project = build(:project, max_queue_size: nil)
      project.save!
      expect(project.max_queue_size).to eq(10)
    end

    it 'generates webhook_secret on create when nil' do
      project = build(:project, webhook_secret: nil)
      project.save!
      expect(project.webhook_secret).to be_present
    end
  end
end
