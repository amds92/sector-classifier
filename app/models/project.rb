class Project < ApplicationRecord
  STATUSES = %w[active disabled].freeze

  has_many :api_keys, dependent: :destroy
  has_many :project_industries, dependent: :destroy
  has_many :industries, through: :project_industries
  has_many :classification_requests, dependent: :destroy

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :status, inclusion: { in: STATUSES }, allow_nil: true

  def api_keys_count
    api_keys.count
  end

  def industries_count
    industries.count
  end
end
