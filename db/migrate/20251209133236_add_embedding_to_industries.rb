class AddEmbeddingToIndustries < ActiveRecord::Migration[7.1]
  def change
    add_column :industries, :embedding, :jsonb, default: {}
    add_index :industries, :embedding, using: :gin
  end
end
