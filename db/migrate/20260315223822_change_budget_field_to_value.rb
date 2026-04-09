# frozen_string_literal: true

class ChangeBudgetFieldToValue < ActiveRecord::Migration[8.0]
  def change
    rename_column :budget_data, :budget, :value
  end
end
