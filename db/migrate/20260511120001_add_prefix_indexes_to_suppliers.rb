# frozen_string_literal: true

class AddPrefixIndexesToSuppliers < ActiveRecord::Migration[8.0]
  def up
    execute <<~SQL.squish
      CREATE INDEX index_suppliers_on_lower_supplier_code_prefix
      ON suppliers (LOWER(supplier_code) text_pattern_ops)
    SQL

    execute <<~SQL.squish
      CREATE INDEX index_suppliers_on_lower_supplier_name_prefix
      ON suppliers (LOWER(supplier_name) text_pattern_ops)
    SQL
  end

  def down
    execute 'DROP INDEX IF EXISTS index_suppliers_on_lower_supplier_code_prefix'
    execute 'DROP INDEX IF EXISTS index_suppliers_on_lower_supplier_name_prefix'
  end
end