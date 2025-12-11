class CreateIndustries < ActiveRecord::Migration[7.1]
  def change
    create_table :industries do |t|
      t.string :name, null: false
      t.string :code
      t.text :description

      t.timestamps
    end

    add_index :industries, :code, unique: true
    add_index :industries, "lower(name)", unique: true
  end
end
