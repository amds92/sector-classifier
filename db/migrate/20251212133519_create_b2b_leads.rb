class CreateB2bLeads < ActiveRecord::Migration[7.1]
  def change
    create_table :b2b_leads do |t|
      t.string :company_name, null: false
      t.string :contact_name, null: false
      t.string :email, null: false
      t.string :phone
      t.text :message
      t.string :industry
      t.string :company_size
      t.string :status, default: 'new', null: false
      t.text :notes
      t.string :source, default: 'landing_page'

      t.timestamps
    end
    
    add_index :b2b_leads, :email
    add_index :b2b_leads, :status
    add_index :b2b_leads, :created_at
  end
end
