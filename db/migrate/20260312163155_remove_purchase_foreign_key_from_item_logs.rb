# frozen_string_literal: true

class RemovePurchaseForeignKeyFromItemLogs < ActiveRecord::Migration[8.0]
  def change
    remove_foreign_key :item_logs, :purchases
    remove_column :item_logs, :purchase_id, :bigint
  end
end
