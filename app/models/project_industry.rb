class ProjectIndustry < ApplicationRecord
  belongs_to :project
  belongs_to :industry

  validates :industry_id, uniqueness: { scope: :project_id }
  validate :unique_industry_name_within_project

  private

  def unique_industry_name_within_project
    return if project.blank? || industry.blank?

    normalized = industry.name.to_s.downcase
    existing = project.industries.where("LOWER(name) = ?", normalized)
    existing = existing.where.not(id: industry.id) if industry.persisted?
    errors.add(:industry, "name already exists in this project") if existing.exists?
  end
end
