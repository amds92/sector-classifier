# frozen_string_literal: true

class Admin::IndustriesController < Admin::BaseController
  before_action :set_industry, only: %i[show edit update destroy]

  def index
    @industries = Industry.order(:name)
    @projects = Project.order(:name)
    respond_to do |format|
      format.html
      format.json { render json: @industries }
    end
  end

  def show
    respond_to do |format|
      format.html
      format.json { render json: @industry }
    end
  end

  def new
    @industry = Industry.new
  end

  def edit; end

  def create
    @industry = Industry.new(industry_params)
    if @industry.save
      redirect_to admin_industries_path, notice: "Industry created"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @industry.update(industry_params)
      redirect_to admin_industry_path(@industry), notice: "Industry updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @industry.destroy
    redirect_to admin_industries_path, notice: "Industry deleted"
  end

  private

  def set_industry
    @industry = Industry.find(params[:id])
  end

  def industry_params
    params.require(:industry).permit(:name, :code, :description)
  end
end
