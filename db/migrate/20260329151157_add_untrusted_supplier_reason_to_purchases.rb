# frozen_string_literal: true

class AddUntrustedSupplierReasonToPurchases < ActiveRecord::Migration[8.0]
  def change
    add_column :purchases, :untrusted_supplier_reason, :string
  end
end
