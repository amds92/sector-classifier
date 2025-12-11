# frozen_string_literal: true

class Admin::ApiKeysController < Admin::BaseController
  before_action :set_project
  before_action :set_api_key, only: %i[destroy update]

  def index
    render json: @project.api_keys.order(created_at: :desc)
  end

  def create
    api_key = @project.api_keys.new(api_key_params)
    if api_key.save
      render json: api_key, status: :created
    else
      render json: { errors: api_key.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @api_key.update(api_key_params)
      render json: @api_key
    else
      render json: { errors: @api_key.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @api_key.destroy
    head :no_content
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def set_api_key
    @api_key = @project.api_keys.find(params[:id])
  end

  def api_key_params
    params.fetch(:api_key, {}).permit(:status, :expires_at, :note)
  end
end
