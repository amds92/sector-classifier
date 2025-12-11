# frozen_string_literal: true

class Admin::BaseController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_admin!
  layout 'admin'

  private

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
