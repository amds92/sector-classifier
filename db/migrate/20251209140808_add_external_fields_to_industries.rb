class AddExternalFieldsToIndustries < ActiveRecord::Migration[7.1]
  def change
    add_column :industries, :external_id, :string
    add_column :industries, :search_terms, :jsonb, default: []
    add_column :industries, :category, :string

    add_index :industries, :external_id, unique: true
  end
end
