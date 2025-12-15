require 'rails_helper'

RSpec.describe ProjectIndustry, type: :model do
  describe 'associations' do
    it { expect(described_class.reflect_on_association(:project).macro).to eq(:belongs_to) }
    it { expect(described_class.reflect_on_association(:industry).macro).to eq(:belongs_to) }
  end

  describe 'validations' do
    it 'enforces unique industry per project' do
      project = create(:project)
      industry = create(:industry)
      create(:project_industry, project: project, industry: industry)

      dupe = build(:project_industry, project: project, industry: industry)
      expect(dupe).not_to be_valid
    end

    it 'enforces unique industry name within project (case-insensitive)' do
      project = create(:project)
      industry1 = create(:industry, name: 'Plumbing')
      create(:project_industry, project: project, industry: industry1)

      # Industry model enforces global case-insensitive uniqueness.
      # To test project-level validation, use a non-persisted industry with the same name.
      unsaved_industry = build(:industry, name: 'plumbing')
      pi = build(:project_industry, project: project, industry: unsaved_industry)
      expect(pi).not_to be_valid
      expect(pi.errors[:industry]).to be_present
    end
  end
end
