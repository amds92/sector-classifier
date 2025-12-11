# frozen_string_literal: true

class User < ApplicationRecord
  # Devise modules
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :trackable, :lockable,
         :confirmable,
         :two_factor_authenticatable,
         otp_secret_encryption_key: ENV['OTP_SECRET_ENCRYPTION_KEY']

  # Validations
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :role, presence: true, inclusion: { in: %w[admin manager viewer] }
  validate :password_complexity, if: :password_required?

  # Scopes
  scope :active, -> { where(active: true) }
  scope :admins, -> { where(role: 'admin') }
  scope :managers, -> { where(role: 'manager') }
  scope :viewers, -> { where(role: 'viewer') }

  # Associations for audit trail
  belongs_to :created_by, class_name: 'User', optional: true
  belongs_to :updated_by, class_name: 'User', optional: true
  
  has_many :created_users, class_name: 'User', foreign_key: 'created_by_id', dependent: :nullify
  has_many :updated_users, class_name: 'User', foreign_key: 'updated_by_id', dependent: :nullify

  # Callbacks
  before_create :generate_api_token
  before_create :set_otp_backup_codes

  # Role helpers
  def admin?
    role == 'admin'
  end

  def manager?
    role == 'manager'
  end

  def viewer?
    role == 'viewer'
  end

  def can_manage_users?
    admin?
  end

  def can_create_leads?
    admin? || manager?
  end

  def can_view_analytics?
    true # All users can view
  end

  # Two-factor authentication
  def otp_mandatory?
    otp_mandatory == true
  end

  def enable_two_factor!
    update!(otp_required_for_login: true)
  end

  def disable_two_factor!
    update!(otp_required_for_login: false)
  end

  def two_factor_enabled?
    otp_required_for_login?
  end

  # Generate QR code for 2FA setup
  def two_factor_qr_code
    require 'rqrcode'
    
    issuer = 'SectorClassifier'
    label = "#{issuer}:#{email}"
    
    provisioning_uri = "otpauth://totp/#{label}?secret=#{otp_secret}&issuer=#{issuer}"
    
    qr = RQRCode::QRCode.new(provisioning_uri)
    qr.as_svg(
      offset: 0,
      color: '000',
      shape_rendering: 'crispEdges',
      module_size: 4
    )
  end

  # API token management
  def regenerate_api_token!
    update!(
      api_token: SecureRandom.hex(32),
      api_token_created_at: Time.current
    )
  end

  def api_token_valid?
    api_token.present? && api_token_created_at.present? &&
      api_token_created_at > 1.year.ago
  end

  # Deactivate user (soft delete)
  def deactivate!
    update!(active: false)
  end

  def activate!
    update!(active: true)
  end

  # Override Devise active_for_authentication?
  def active_for_authentication?
    super && active?
  end

  # Custom message for inactive users
  def inactive_message
    active? ? super : :account_inactive
  end

  private

  def generate_api_token
    self.api_token = SecureRandom.hex(32)
    self.api_token_created_at = Time.current
  end

  def set_otp_backup_codes
    return if otp_backup_codes.present?
    
    # Generate 10 backup codes
    self.otp_backup_codes = Array.new(10) { SecureRandom.hex(4) }
  end

  def password_complexity
    return if password.blank?

    errors.add :password, 'must include at least one lowercase letter' unless password.match?(/[a-z]/)
    errors.add :password, 'must include at least one uppercase letter' unless password.match?(/[A-Z]/)
    errors.add :password, 'must include at least one digit' unless password.match?(/\d/)
    errors.add :password, 'must be at least 8 characters long' unless password.length >= 8
  end

  def password_required?
    !persisted? || password.present? || password_confirmation.present?
  end
end
