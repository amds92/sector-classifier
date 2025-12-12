# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController
  prepend_before_action :authenticate_with_otp_two_factor,
    if: -> { action_name == 'create' && otp_two_factor_enabled? }

  protected

  def otp_two_factor_enabled?
    find_user&.otp_required_for_login?
  end

  def authenticate_with_otp_two_factor
    user = find_user
    otp_code = params[:otp_attempt]
    
    # If we have OTP code, we're in verification step (user already validated password)
    if otp_code.present? && session[:otp_user_id].present?
      # Verify OTP code
      if user && user.validate_and_consume_otp!(otp_code)
        session.delete(:otp_user_id)
        sign_in(user)
        redirect_to after_sign_in_path_for(user)
      else
        flash.now[:alert] = 'Invalid two-factor code'
        @user = user
        @require_otp = true
        render 'users/sessions/otp', status: :unprocessable_entity
      end
      return
    end
    
    # First step: validate email/password
    if user&.valid_password?(password_from_params)
      if user.otp_required_for_login?
        # Store user ID in session for OTP verification step
        session[:otp_user_id] = user.id
        # Show OTP input form
        @user = user
        @require_otp = true
        render 'users/sessions/otp', status: :ok
      else
        # No 2FA required, proceed normally
        sign_in(user)
        redirect_to after_sign_in_path_for(user)
      end
    else
      # Invalid password
      flash.now[:alert] = 'Invalid email or password'
      render :new, status: :unauthorized
    end
  end

  def find_user
    if session[:otp_user_id]
      User.find_by(id: session[:otp_user_id])
    elsif params[:user]
      User.find_by(email: params.dig(:user, :email))
    end
  end

  def password_from_params
    params.dig(:user, :password)
  end

  def after_sign_in_path_for(resource)
    # Check if 2FA is mandatory but not enabled
    if resource.otp_mandatory? && !resource.otp_required_for_login?
      flash[:alert] = 'Two-factor authentication is required. Please set it up now.'
      return setup_two_factor_admin_user_path(resource)
    end
    
    stored_location_for(resource) || admin_dashboard_path
  end
end
