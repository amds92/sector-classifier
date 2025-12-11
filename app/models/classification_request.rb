class ClassificationRequest < ApplicationRecord
  STATUSES = %w[ok no_match error].freeze

  belongs_to :project
  belongs_to :api_key
  belongs_to :industry, optional: true

  validates :request_text, presence: true
  validates :status, inclusion: { in: STATUSES }
end
