# frozen_string_literal: true

class Admin::DashboardController < Admin::BaseController
  def index
    # User stats
    @users_count = User.count
    @admins_count = User.admins.count
    @managers_count = User.managers.count
    @viewers_count = User.viewers.count
    @active_users_count = User.active.count
    @users_with_2fa = User.where(otp_required_for_login: true).count
    
    # Original stats
    @projects_count = Project.count
    @industries_count = Industry.count
    @requests_count = ClassificationRequest.count
    
    # Recent data
    @latest_requests = ClassificationRequest.order(created_at: :desc).limit(10).includes(:project, :industry)
    @recent_users = User.order(created_at: :desc).limit(5)
  end
end
