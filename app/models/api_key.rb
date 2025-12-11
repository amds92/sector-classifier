class ApiKey < ApplicationRecord
  STATUSES = %w[active revoked expired].freeze

  belongs_to :project
  has_many :classification_requests, dependent: :nullify

  before_validation :ensure_token

  validates :token, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }

  scope :active, -> { where(status: "active") }

  def expired?
    expires_at.present? && expires_at < Time.current
  end

  private

  def ensure_token
    self.token ||= SecureRandom.hex(20)
    self.status ||= "active"
  end
end
