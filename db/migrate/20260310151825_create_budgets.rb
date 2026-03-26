# frozen_string_literal: true

class CreateBudgets < ActiveRecord::Migration[8.0]
  def change
    create_table :budgets do |t|
      t.string :cost_code
      t.string :budget_type
      t.string :purpose, null: true
      t.timestamp :removed_at, null: true
      t.timestamps
    end
    add_index :budgets, :removed_at
    add_index :budgets, :cost_code, unique: true
  end
end
