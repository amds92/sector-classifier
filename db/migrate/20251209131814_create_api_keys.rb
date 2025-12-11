class CreateApiKeys < ActiveRecord::Migration[7.1]
  def change
    create_table :api_keys do |t|
      t.references :project, null: false, foreign_key: true
      t.string :token, null: false
      t.string :status, null: false, default: "active"
      t.datetime :last_used_at
      t.datetime :expires_at
      t.string :note

      t.timestamps
    end

    add_index :api_keys, :token, unique: true
    add_index :api_keys, :status
  end
end
