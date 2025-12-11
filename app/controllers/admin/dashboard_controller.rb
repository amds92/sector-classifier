# frozen_string_literal: true

class Admin::DashboardController < Admin::BaseController
  def index
    @projects_count = Project.count
    @industries_count = Industry.count
    @requests_count = ClassificationRequest.count
    @latest_requests = ClassificationRequest.order(created_at: :desc).limit(10).includes(:project, :industry)
  end
end
