# frozen_string_literal: true

class AddTwoFactorMandatoryToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :otp_mandatory, :boolean, default: false, null: false
    add_index :users, :otp_mandatory
  end
end
