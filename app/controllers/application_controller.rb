class ApplicationController < ActionController::Base
  include Pundit::Authorization

  before_action :configure_permitted_parameters, if: :devise_controller?
  
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_in, keys: [:otp_attempt])
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end

  # Authenticate via API token (for API endpoints)
  def authenticate_api_token!
    token = request.headers['X-API-Key'] || params[:api_key]
    
    if token.blank?
      respond_to do |format|
        format.json { render json: { error: 'API token is required' }, status: :unauthorized }
        format.html { redirect_to new_user_session_path, alert: 'Please sign in' }
      end
      return
    end

    user = User.active.find_by(api_token: token)
    
    if user.blank? || !user.api_token_valid?
      respond_to do |format|
        format.json { render json: { error: 'Invalid or expired API token' }, status: :unauthorized }
        format.html { redirect_to new_user_session_path, alert: 'Invalid session' }
      end
      return
    end

    sign_in(user, store: false)
  end

  # Override Devise's authenticate_user! to support both session and API token
  def authenticate_user!
    if request.headers['X-API-Key'].present? || params[:api_key].present?
      authenticate_api_token!
    else
      super
    end
  end

  private

  def user_not_authorized
    respond_to do |format|
      format.json do
        render json: {
          error: 'You are not authorized to perform this action'
        }, status: :forbidden
      end
      format.html do
        flash[:alert] = 'You are not authorized to perform this action'
        redirect_to(request.referrer || root_path)
      end
    end
  end
end
