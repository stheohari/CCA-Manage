# frozen_string_literal: true

class AddPriorityWeightingToPurchases < ActiveRecord::Migration[8.0]
  def change
    add_column :purchases, :priority_weighting, :integer, null: false, default: 1
    add_index  :purchases, :priority_weighting
  end
end
