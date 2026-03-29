# frozen_string_literal: true

class FixIndexInPurchases < ActiveRecord::Migration[8.0]
  def change
    remove_index :purchases, name: 'index_purchases_on_status'
  end
end
