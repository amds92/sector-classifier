# frozen_string_literal: true

class Admin::ProjectsController < Admin::BaseController
  before_action :set_project, only: %i[show edit update destroy regenerate_webhook_secret]

  def index
    @projects = Project.all.order(:name)
    respond_to do |format|
      format.html
      format.json { render json: @projects.as_json(only: %i[id name status api_rate_limit], methods: [:industries_count, :api_keys_count]) }
    end
  end

  def edit
  end

  def show
    respond_to do |format|
      format.html
      format.json do
        render json: @project.as_json(
          only: %i[id name status api_rate_limit],
          methods: [:industries_count, :api_keys_count],
          include: {
            api_keys: { only: %i[id token status last_used_at expires_at note] },
            industries: { only: %i[id name code description] }
          }
        )
      end
    end
  end

  def create
    project = Project.new(project_params)
    if project.save
      respond_to do |format|
        format.html { redirect_to admin_project_path(project), notice: "Project created" }
        format.json { render json: project, status: :created }
      end
    else
      respond_to do |format|
        format.html do
          @project = project
          render :new, status: :unprocessable_entity
        end
        format.json { render json: { errors: project.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def update
    if @project.update(project_params)
      respond_to do |format|
        format.html { redirect_to admin_project_path(@project), notice: "Project updated" }
        format.json { render json: @project }
      end
    else
      respond_to do |format|
        format.html { render :show, status: :unprocessable_entity }
        format.json { render json: { errors: @project.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    @project.destroy
    respond_to do |format|
      format.html { redirect_to admin_projects_path, notice: "Project deleted" }
      format.json { head :no_content }
    end
  end

  def regenerate_webhook_secret
    @project.regenerate_webhook_secret!
    respond_to do |format|
      format.html { redirect_to admin_project_path(@project), notice: "Webhook secret regenerated successfully" }
      format.json { render json: { webhook_secret: @project.webhook_secret } }
    end
  end

  private

  def set_project
    @project = Project.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :status, :api_rate_limit, :webhook_url, :webhook_enabled, :max_queue_size)
  end
end
