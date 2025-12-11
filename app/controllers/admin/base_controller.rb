# frozen_string_literal: true

class Admin::BaseController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_two_factor_configured!
  before_action :ensure_admin!
  layout 'admin'

  private

  def ensure_two_factor_configured!
    return unless current_user
    return if controller_name == 'two_factor' # Allow access to 2FA setup
    
    # Check if 2FA is mandatory but not configured
    if current_user.respond_to?(:otp_mandatory?) && 
       current_user.otp_mandatory? && 
       !current_user.otp_required_for_login?
      
      flash[:alert] = 'Two-factor authentication is required. Please set it up now to continue.'
      redirect_to setup_two_factor_admin_user_path(current_user)
    end
  end

  def ensure_admin!
    unless current_user&.admin?
      respond_to do |format|
        format.html do
          flash[:alert] = 'Access denied. Admin privileges required.'
          redirect_to root_path
        end
        format.json do
          render json: { error: 'Access denied. Admin privileges required.' }, status: :forbidden
        end
      end
    end
  end
end
