class AddWebhookToProjects < ActiveRecord::Migration[7.1]
  def change
    add_column :projects, :webhook_url, :string
    add_column :projects, :webhook_secret, :string
    add_column :projects, :active_jobs_count, :integer, default: 0, null: false
    add_column :projects, :max_queue_size, :integer, default: 10, null: false
    add_column :projects, :webhook_enabled, :boolean, default: false, null: false
    
    add_index :projects, :webhook_url
  end
end
