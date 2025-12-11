class CreateProjects < ActiveRecord::Migration[7.1]
  def change
    create_table :projects do |t|
      t.string :name
      t.string :status
      t.integer :api_rate_limit

      t.timestamps
    end
  end
end
