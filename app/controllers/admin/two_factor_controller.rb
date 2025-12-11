# frozen_string_literal: true

module Admin
  class TwoFactorController < Admin::BaseController
    skip_before_action :ensure_admin!
    before_action :set_user
    
    # GET /admin/users/:user_id/two_factor/setup
    def setup
      authorize @user, :manage_two_factor?
      
      if @user.otp_required_for_login?
        flash[:notice] = 'Two-factor authentication is already enabled'
        redirect_to admin_user_path(@user)
        return
      end
      
      # Generate OTP secret (don't save yet - will save after verification)
      @user.otp_secret = User.generate_otp_secret
      
      # Store secret in session temporarily for verification
      session[:otp_secret_temp] = @user.otp_secret
      
      # Generate QR code
      require 'rqrcode'
      
      issuer = 'Sector Intelligence'
      label = "#{issuer}:#{@user.email}"
      
      provisioning_uri = @user.otp_provisioning_uri(label, issuer: issuer)
      @qr_code = RQRCode::QRCode.new(provisioning_uri)
    end
    
    # POST /admin/users/:user_id/two_factor/enable
    def enable
      authorize @user, :manage_two_factor?
      
      otp_code = params[:otp_attempt]
      
      if otp_code.blank?
        flash[:alert] = 'Please enter the verification code'
        redirect_to setup_two_factor_admin_user_path(@user)
        return
      end
      
      # Retrieve secret from session
      temp_secret = session[:otp_secret_temp]
      
      if temp_secret.blank?
        flash[:alert] = 'Session expired. Please start the setup again.'
        redirect_to setup_two_factor_admin_user_path(@user)
        return
      end
      
      # Set the secret temporarily for validation (don't save yet)
      @user.otp_secret = temp_secret
      
      # Validate the OTP code without consuming (no DB save)
      require 'rotp'
      totp = ROTP::TOTP.new(temp_secret)
      current_timestamp = totp.verify(otp_code, drift_behind: 30, drift_ahead: 30)
      
      if current_timestamp
        # Valid code! Now save everything
        @user.otp_required_for_login = true
        @user.consumed_timestep = current_timestamp
        
        # Save with validations disabled to avoid encryption issues
        if @user.save(validate: false)
          # Clear session
          session.delete(:otp_secret_temp)
          
          # Reload user to ensure changes are persisted
          @user.reload
          
          flash[:notice] = "Two-factor authentication enabled successfully! You can now access the system."
          redirect_to admin_dashboard_path
        else
          flash[:alert] = "Failed to save 2FA settings: #{@user.errors.full_messages.join(', ')}"
          redirect_to setup_two_factor_admin_user_path(@user)
        end
      else
        flash[:alert] = 'Invalid verification code. Please try again.'
        redirect_to setup_two_factor_admin_user_path(@user)
      end
    end
    
    # DELETE /admin/users/:user_id/two_factor
    def destroy
      authorize @user, :manage_two_factor?
      
      @user.update!(
        otp_required_for_login: false,
        otp_secret: nil
      )
      
      flash[:notice] = 'Two-factor authentication disabled'
      redirect_to admin_user_path(@user)
    end
    
    # POST /admin/users/:user_id/two_factor/enforce
    def enforce
      authorize @user, :update?
      
      unless current_user.admin?
        flash[:alert] = 'Only admins can enforce 2FA'
        redirect_to admin_user_path(@user)
        return
      end
      
      @user.update!(otp_required_for_login: true)
      flash[:notice] = 'Two-factor authentication enforced for this user'
      redirect_to admin_user_path(@user)
    end
    
    private
    
    def set_user
      @user = User.find(params[:id])
    end
  end
end
