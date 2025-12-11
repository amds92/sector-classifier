class CreateProjectIndustries < ActiveRecord::Migration[7.1]
  def change
    create_table :project_industries do |t|
      t.references :project, null: false, foreign_key: true
      t.references :industry, null: false, foreign_key: true

      t.timestamps
    end

    add_index :project_industries, [:project_id, :industry_id], unique: true
  end
end
