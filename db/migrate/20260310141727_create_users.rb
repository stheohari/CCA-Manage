# frozen_string_literal: true

class CreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      t.string :username
      t.string :first_name
      t.string :surname
      t.string :email
      t.string :user_type

      t.timestamps
    end
  end
end
