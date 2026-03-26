# frozen_string_literal: true

class AddUniqueConstraints < ActiveRecord::Migration[8.0]
  def change
    add_index :users, :username, unique: true
    add_index :suppliers, :supplier_code, unique: true
  end
end
