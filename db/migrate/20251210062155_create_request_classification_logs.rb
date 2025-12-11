class CreateRequestClassificationLogs < ActiveRecord::Migration[7.1]
  def change
    create_table :request_classification_logs do |t|
      t.references :project, null: false, foreign_key: true
      t.references :api_key, null: true, foreign_key: true
      t.text :request_text, null: false
      t.jsonb :raw_response_json, null: false, default: {}
      t.string :status

      t.timestamps
    end

    add_index :request_classification_logs, :created_at
  end
end
