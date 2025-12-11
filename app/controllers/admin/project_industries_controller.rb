# frozen_string_literal: true

class Admin::ProjectIndustriesController < Admin::BaseController
  before_action :set_project

  def index
    render json: @project.industries.order(:name)
  end

  def create
    industry = Industry.find(params.require(:industry_id))
    join = @project.project_industries.find_or_create_by!(industry:)
    render json: join.industry, status: :created
  end

  def destroy
    join = @project.project_industries.find_by!(industry_id: params[:id])
    join.destroy
    head :no_content
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end
end
