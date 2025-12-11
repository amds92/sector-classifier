# frozen_string_literal: true

module Admin
  class SettingsController < Admin::BaseController
    # GET /admin/settings/security
    def security
      @users_without_2fa = User.active.where(otp_required_for_login: false).order(:role, :name)
      @users_with_2fa = User.active.where(otp_required_for_login: true).order(:role, :name)
    end
    
    # POST /admin/settings/enforce_2fa_for_role
    def enforce_2fa_for_role
      role = params[:role]
      
      unless %w[admin manager viewer].include?(role)
        flash[:alert] = 'Invalid role'
        redirect_to security_admin_settings_path
        return
      end
      
      users = User.where(role: role, otp_required_for_login: false)
      count = users.update_all(otp_mandatory: true)
      
      flash[:notice] = "2FA enforcement set for #{count} #{role.pluralize}"
      redirect_to security_admin_settings_path
    end
    
    # POST /admin/settings/enforce_2fa_globally
    def enforce_2fa_globally
      count = User.where(otp_required_for_login: false).update_all(otp_mandatory: true)
      
      flash[:notice] = "2FA enforcement set for #{count} users globally"
      redirect_to security_admin_settings_path
    end
    
    # POST /admin/settings/remove_2fa_enforcement
    def remove_2fa_enforcement
      User.update_all(otp_mandatory: false)
      
      flash[:notice] = '2FA enforcement removed for all users'
      redirect_to security_admin_settings_path
    end
  end
end
