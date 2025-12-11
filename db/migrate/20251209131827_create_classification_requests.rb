class CreateClassificationRequests < ActiveRecord::Migration[7.1]
  def change
    create_table :classification_requests do |t|
      t.references :project, null: false, foreign_key: true
      t.references :api_key, null: false, foreign_key: true
      t.references :industry, null: true, foreign_key: true
      t.text :request_text, null: false
      t.string :status, null: false, default: "ok"
      t.decimal :score, precision: 6, scale: 3
      t.jsonb :meta_data, default: {}

      t.timestamps
    end

    add_index :classification_requests, :status
    add_index :classification_requests, :created_at
  end
end
