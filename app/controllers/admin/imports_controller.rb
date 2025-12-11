# frozen_string_literal: true

require "csv"

class Admin::ImportsController < Admin::BaseController
  def create
    project = Project.find_by(id: params[:project_id])
    return render json: { error: "project_id param required" }, status: :bad_request if project.blank?

    file = params[:file]
    return render json: { error: "file param required" }, status: :bad_request if file.blank?

    path = file.respond_to?(:path) ? file.path : file.tempfile.path
    rows_enum = Importers::IndustryFile.new(path).each_row
    counts = Importers::IndustryImport.new(batch_size: 1000).call(rows_enum, project)
    respond_to do |format|
      format.json { render json: counts }
      format.html { redirect_to admin_industries_path, notice: "Import done: created #{counts[:created]}, updated #{counts[:updated]}, linked #{counts[:linked]}" }
    end
  rescue => e
    respond_to do |format|
      format.json { render json: { error: e.message }, status: :unprocessable_entity }
      format.html { redirect_to admin_industries_path, alert: "Import failed: #{e.message}" }
    end
  end
end
