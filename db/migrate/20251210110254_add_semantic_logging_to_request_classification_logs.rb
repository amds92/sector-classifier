class AddSemanticLoggingToRequestClassificationLogs < ActiveRecord::Migration[7.1]
  def change
    change_table :request_classification_logs, bulk: true do |t|
      t.jsonb :response_payload, default: {}
      t.jsonb :validator_logs, default: []
      t.jsonb :pipeline_steps, default: []
    end

    add_index :request_classification_logs, :created_at unless index_exists?(:request_classification_logs, :created_at)
  end
end
