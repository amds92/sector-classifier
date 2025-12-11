class CreateIndustryEmbeddings < ActiveRecord::Migration[7.1]
  def change
    create_table :industry_embeddings do |t|
      t.references :industry, null: false, foreign_key: true
      t.string :term
      t.jsonb :embedding
      t.string :industry_name
      t.string :category

      t.timestamps
    end

    add_index :industry_embeddings, :term
  end
end
