# frozen_string_literal: true

class HomeController < ApplicationController
  skip_before_action :verify_authenticity_token, only: [:index]

  def index
    if user_signed_in?
      redirect_to admin_dashboard_path
    else
      redirect_to new_user_session_path
    end
  end
end
