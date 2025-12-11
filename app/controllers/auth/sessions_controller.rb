# frozen_string_literal: true

module Auth
  class SessionsController < Devise::SessionsController
    skip_before_action :verify_authenticity_token
    respond_to :json

    # POST /auth/login
    def create
      self.resource = warden.authenticate!(auth_options)
      
      if resource.otp_required_for_login?
        # User has 2FA enabled, need OTP verification
        render json: {
          requires_two_factor: true,
          message: 'Please provide your two-factor authentication code'
        }, status: :ok
      else
        # Normal login
        sign_in(resource_name, resource)
        render json: {
          message: 'Logged in successfully',
          user: resource.as_json(only: [:id, :email, :name, :role]),
          api_token: resource.api_token
        }, status: :ok
      end
    end

    # POST /auth/verify_otp
    def verify_otp
      self.resource = warden.authenticate!(auth_options)
      
      if resource.validate_and_consume_otp!(params[:otp_attempt])
        sign_in(resource_name, resource)
        render json: {
          message: 'Logged in successfully',
          user: resource.as_json(only: [:id, :email, :name, :role]),
          api_token: resource.api_token
        }, status: :ok
      else
        render json: {
          error: 'Invalid two-factor code'
        }, status: :unauthorized
      end
    end

    # DELETE /auth/logout
    def destroy
      if current_user
        sign_out(resource_name)
        render json: {
          message: 'Logged out successfully'
        }, status: :ok
      else
        render json: {
          error: 'Not logged in'
        }, status: :unauthorized
      end
    end

    private

    def respond_with(resource, _opts = {})
      render json: {
        message: 'Logged in successfully',
        user: resource.as_json(only: [:id, :email, :name, :role]),
        api_token: resource.api_token
      }, status: :ok
    end

    def respond_to_on_destroy
      render json: {
        message: 'Logged out successfully'
      }, status: :ok
    end
  end
end
