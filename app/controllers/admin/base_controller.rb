# frozen_string_literal: true

class Admin::BaseController < ActionController::Base
  protect_from_forgery with: :exception
  before_action :authenticate_admin!
  layout "admin"

  private

  def authenticate_admin!
    user = ENV.fetch("ADMIN_USER", "admin")
    password = ENV.fetch("ADMIN_PASSWORD", "admin")

    authenticate_or_request_with_http_basic do |u, p|
      ActiveSupport::SecurityUtils.secure_compare(u, user) &&
        ActiveSupport::SecurityUtils.secure_compare(p, password)
    end
  end
end
