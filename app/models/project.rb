class Project < ApplicationRecord
  STATUSES = %w[active disabled].freeze

  has_many :api_keys, dependent: :destroy
  has_many :project_industries, dependent: :destroy
  has_many :industries, through: :project_industries
  has_many :classification_requests, dependent: :destroy

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :status, inclusion: { in: STATUSES }, allow_nil: true
  validates :webhook_url, format: { with: URI::DEFAULT_PARSER.make_regexp(['http', 'https']), allow_blank: true }
  validates :max_queue_size, numericality: { greater_than: 0, less_than_or_equal_to: 50 }, allow_nil: true

  before_validation :set_default_queue_size
  before_create :generate_webhook_secret

  def api_keys_count
    api_keys.count
  end

  def industries_count
    industries.count
  end

  # Webhook methods
  def webhook_configured?
    webhook_url.present? && webhook_secret.present?
  end

  def generate_webhook_secret
    self.webhook_secret ||= SecureRandom.hex(32)
  end

  def regenerate_webhook_secret!
    update!(webhook_secret: SecureRandom.hex(32))
  end

  # Queue management
  def queue_stats
    ProjectQueueManager.new.queue_stats(self)
  end

  def active_requests
    classification_requests.where(job_status: 'processing')
  end

  def queued_requests
    classification_requests.where(job_status: 'queued').order(:created_at)
  end

  def can_accept_request?
    active_jobs_count < 1
  end

  def queue_full?
    queued_requests.count >= max_queue_size
  end

  private

  def set_default_queue_size
    self.max_queue_size ||= 10
  end
end
