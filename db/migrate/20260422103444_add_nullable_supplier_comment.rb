# frozen_string_literal: true

class AddNullableSupplierComment < ActiveRecord::Migration[8.0]
  def change
    add_column :suppliers, :comment, :string, null: true
  end
end
