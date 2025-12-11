require Rails.root.join("lib/importers/industry_file")
require Rails.root.join("lib/importers/industry_import")

namespace :import do
  desc "Import industries for a project from CSV or JSON. Usage: rake import:industries[PROJECT_ID,/path/to/file.{csv,json}]"
  task :industries, %i[project_id path] => :environment do |_, args|
    project_id = args[:project_id].presence || abort("project_id required")
    path = args[:path].presence || abort("path required")
    project = Project.find(project_id)

    puts "Importing industries for project #{project.name} from #{path}"
    rows_enum = Importers::IndustryFile.new(path).each_row
    totals = Importers::IndustryImport.new.call(rows_enum, project)
    puts "Done. created=#{totals[:created]} updated=#{totals[:updated]} linked=#{totals[:linked]}"
  end
end
