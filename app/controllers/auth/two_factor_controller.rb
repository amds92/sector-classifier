# frozen_string_literal: true

module Auth
  class TwoFactorController < ApplicationController
    before_action :authenticate_user!

    # GET /auth/two_factor/setup
    def show
      if current_user.otp_secret.blank?
        # Generate new OTP secret
        current_user.otp_secret = User.generate_otp_secret
        current_user.save!
      end

      render json: {
        secret: current_user.otp_secret,
        qr_code: current_user.two_factor_qr_code,
        backup_codes: current_user.otp_backup_codes,
        enabled: current_user.two_factor_enabled?,
        provisioning_uri: provisioning_uri
      }
    end

    # POST /auth/two_factor/enable
    def enable
      unless current_user.otp_secret.present?
        return render json: {
          error: 'Two-factor setup not initialized. Call GET /auth/two_factor/setup first'
        }, status: :unprocessable_entity
      end

      if current_user.validate_and_consume_otp!(params[:otp_attempt])
        current_user.enable_two_factor!
        
        render json: {
          message: 'Two-factor authentication enabled successfully',
          backup_codes: current_user.otp_backup_codes
        }, status: :ok
      else
        render json: {
          error: 'Invalid verification code'
        }, status: :unprocessable_entity
      end
    end

    # POST /auth/two_factor/disable
    def disable
      if params[:otp_attempt].present?
        if current_user.validate_and_consume_otp!(params[:otp_attempt])
          current_user.disable_two_factor!
          
          render json: {
            message: 'Two-factor authentication disabled successfully'
          }, status: :ok
        else
          render json: {
            error: 'Invalid verification code'
          }, status: :unprocessable_entity
        end
      elsif params[:backup_code].present?
        if current_user.invalidate_otp_backup_code!(params[:backup_code])
          current_user.disable_two_factor!
          
          render json: {
            message: 'Two-factor authentication disabled using backup code'
          }, status: :ok
        else
          render json: {
            error: 'Invalid backup code'
          }, status: :unprocessable_entity
        end
      else
        render json: {
          error: 'Either otp_attempt or backup_code is required'
        }, status: :unprocessable_entity
      end
    end

    # POST /auth/two_factor/regenerate_backup_codes
    def regenerate_backup_codes
      unless current_user.two_factor_enabled?
        return render json: {
          error: 'Two-factor authentication is not enabled'
        }, status: :unprocessable_entity
      end

      if current_user.validate_and_consume_otp!(params[:otp_attempt])
        current_user.update!(otp_backup_codes: Array.new(10) { SecureRandom.hex(4) })
        
        render json: {
          message: 'Backup codes regenerated successfully',
          backup_codes: current_user.otp_backup_codes
        }, status: :ok
      else
        render json: {
          error: 'Invalid verification code'
        }, status: :unprocessable_entity
      end
    end

    private

    def provisioning_uri
      issuer = 'SectorClassifier'
      label = "#{issuer}:#{current_user.email}"
      "otpauth://totp/#{label}?secret=#{current_user.otp_secret}&issuer=#{issuer}"
    end
  end
end
