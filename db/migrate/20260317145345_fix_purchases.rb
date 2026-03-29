# frozen_string_literal: true

class FixPurchases < ActiveRecord::Migration[8.0]
  def change
    remove_column :purchases, :status
  end
end
