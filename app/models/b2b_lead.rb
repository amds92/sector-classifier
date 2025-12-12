class B2bLead < ApplicationRecord
  STATUSES = %w[new contacted qualified negotiating won lost].freeze
  COMPANY_SIZES = ['1-10', '11-50', '51-200', '201-500', '501-1000', '1000+'].freeze
  
  validates :company_name, presence: true, length: { maximum: 255 }
  validates :contact_name, presence: true, length: { maximum: 255 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :status, inclusion: { in: STATUSES }
  validates :company_size, inclusion: { in: COMPANY_SIZES }, allow_blank: true
  
  scope :recent, -> { order(created_at: :desc) }
  scope :by_status, ->(status) { where(status: status) }
  scope :new_leads, -> { where(status: 'new') }
  scope :contacted, -> { where(status: 'contacted') }
  
  after_create :send_notification
  
  def self.status_badge_color(status)
    case status
    when 'new' then 'bg-blue-100 text-blue-800'
    when 'contacted' then 'bg-yellow-100 text-yellow-800'
    when 'qualified' then 'bg-purple-100 text-purple-800'
    when 'negotiating' then 'bg-orange-100 text-orange-800'
    when 'won' then 'bg-green-100 text-green-800'
    when 'lost' then 'bg-red-100 text-red-800'
    else 'bg-gray-100 text-gray-800'
    end
  end
  
  private
  
  def send_notification
    # Email notification will be sent via mailer
    B2bLeadMailer.new_lead_notification(self).deliver_later
  rescue => e
    Rails.logger.error("Failed to send B2B lead notification: #{e.message}")
  end
end
