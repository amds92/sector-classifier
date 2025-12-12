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

  # Override devise-two-factor's otp_secret getter to return plain text
  # We're storing secrets as plain text in encrypted_otp_secret field
  def otp_secret
    read_attribute(:encrypted_otp_secret)
  end

  def otp_secret=(value)
    write_attribute(:encrypted_otp_secret, value)
  end

  # Override validate_and_consume_otp! to use our plain text secret
  def validate_and_consume_otp!(code, options = {})
    return false if otp_secret.blank?
    
    require 'rotp'
    totp = ROTP::TOTP.new(otp_secret)
    
    # Verify with drift tolerance
    drift_behind = options[:drift_behind] || 30
    drift_ahead = options[:drift_ahead] || 30
    
    last_consumed_timestep = consumed_timestep || 0
    
    # Verify code with drift
    timestamp = totp.verify(code, drift_behind: drift_behind, drift_ahead: drift_ahead, after: last_consumed_timestep)
    
    if timestamp
      # Update consumed timestep to prevent replay attacks
      update_columns(consumed_timestep: timestamp, updated_at: Time.current)
      return true
    end
    
    false
  end

  def two_factor_enabled?
    otp_required_for_login?
  end
  
  # Send 2FA QR code recovery email
  def send_2fa_recovery_email
    return false unless otp_required_for_login? && otp_secret.present?
    
    require 'rqrcode'
    
    issuer = 'Sector Intelligence'
    label = "#{issuer}:#{email}"
    provisioning_uri = otp_provisioning_uri(label, issuer: issuer)
    
    qr_code = RQRCode::QRCode.new(provisioning_uri)
    qr_code_svg = qr_code.as_svg(
      offset: 0,
      color: '000',
      shape_rendering: 'crispEdges',
      module_size: 6,
      standalone: true
    )
    
    TwoFactorMailer.qr_code_email(self, qr_code_svg).deliver_later
    true
  rescue => e
    Rails.logger.error "Failed to send 2FA recovery email: #{e.message}"
    false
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
