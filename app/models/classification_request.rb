class ClassificationRequest < ApplicationRecord
  STATUSES = %w[ok no_match error].freeze
  JOB_STATUSES = %w[sync queued processing completed failed rejected].freeze

  belongs_to :project
  belongs_to :api_key
  belongs_to :industry, optional: true

  validates :request_text, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :job_status, inclusion: { in: JOB_STATUSES }

  before_create :generate_job_id, if: :async_request?

  # Scopes
  scope :async_jobs, -> { where.not(job_status: 'sync') }
  scope :sync_jobs, -> { where(job_status: 'sync') }
  scope :queued, -> { where(job_status: 'queued') }
  scope :processing, -> { where(job_status: 'processing') }
  scope :completed, -> { where(job_status: 'completed') }
  scope :failed, -> { where(job_status: 'failed') }
  scope :pending, -> { where(job_status: ['queued', 'processing']) }

  # Job status helpers
  def async_request?
    job_status != 'sync'
  end

  def pending?
    ['queued', 'processing'].include?(job_status)
  end

  def completed?
    job_status == 'completed'
  end

  def failed?
    job_status == 'failed'
  end

  def processing?
    job_status == 'processing'
  end

  def queued?
    job_status == 'queued'
  end

  # Webhook status
  def webhook_delivered?
    webhook_delivered_at.present?
  end

  def webhook_failed?
    webhook_error.present? && !webhook_delivered?
  end

  # Processing time
  def processing_duration
    return nil unless started_at && completed_at
    completed_at - started_at
  end

  def processing_duration_ms
    return nil unless processing_duration
    (processing_duration * 1000).round
  end

  private

  def generate_job_id
    self.job_id ||= SecureRandom.uuid
  end
end
