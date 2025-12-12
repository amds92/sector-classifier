class AddAsyncFieldsToClassificationRequests < ActiveRecord::Migration[7.1]
  def change
    add_column :classification_requests, :job_id, :string
    add_column :classification_requests, :job_status, :string, default: 'sync', null: false
    add_column :classification_requests, :webhook_delivered_at, :datetime
    add_column :classification_requests, :webhook_response_code, :integer
    add_column :classification_requests, :webhook_error, :text
    add_column :classification_requests, :retry_count, :integer, default: 0, null: false
    add_column :classification_requests, :started_at, :datetime
    add_column :classification_requests, :completed_at, :datetime
    
    add_index :classification_requests, :job_id, unique: true
    add_index :classification_requests, :job_status
    add_index :classification_requests, [:project_id, :job_status]
  end
end
