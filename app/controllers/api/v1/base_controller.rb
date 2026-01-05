# frozen_string_literal: true

class Api::V1::BaseController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :authenticate_api_key!

  attr_reader :current_project, :current_api_key

  private

  def authenticate_api_key!
    token = request.headers["X-Api-Key"] || params[:api_key]
    render_unauthorized("missing API key") && return if token.blank?

    @current_api_key = ApiKey.active.find_by(token: token)
    render_unauthorized("invalid API key") && return if @current_api_key.nil?
    render_unauthorized("expired API key") && return if @current_api_key.expired?

    @current_project = @current_api_key.project
    render_unauthorized("project disabled") && return if @current_project.status == "disabled"

    @current_api_key.update_column(:last_used_at, Time.current)
  end

  def render_unauthorized(message)
    render json: { error: message }, status: :unauthorized
  end

  def serialize_industry(industry)
    industry.as_json(only: %i[id name code description external_id category])
  end
end
