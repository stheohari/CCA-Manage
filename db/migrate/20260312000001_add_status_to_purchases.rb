# frozen_string_literal: true

# T-05: Purchase status is required for CanCanCan permission checks on approval workflow stages.
class AddStatusToPurchases < ActiveRecord::Migration[8.0]
  def change
    add_column :purchases, :status, :string, default: 'draft', null: false
    add_index :purchases, :status
  end
end
