# frozen_string_literal: true

class CreateSupplierLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :supplier_logs do |t|
      t.string :field_changed
      t.string :old_value
      t.string :new_value

      t.timestamps
    end
  end
end
