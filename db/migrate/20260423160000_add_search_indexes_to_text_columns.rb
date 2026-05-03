# frozen_string_literal: true

class AddSearchIndexesToTextColumns < ActiveRecord::Migration[8.0]
  def up
    # Enable pg_trgm for trigram-based text search indexes.
    # Ransack _cont filters generate ILIKE '%term%' which needs GIN trigram
    # Standard btree indexes only help with prefix matching.
    enable_extension 'pg_trgm'

    add_index :purchases, :brief_description, using: :gin,
              opclass: :gin_trgm_ops,
              name: 'index_purchases_on_brief_description_trgm',
              if_not_exists: true

    add_index :items, :product_code, using: :gin,
              opclass: :gin_trgm_ops,
              name: 'index_items_on_product_code_trgm',
              if_not_exists: true

    add_index :items, :description, using: :gin,
              opclass: :gin_trgm_ops,
              name: 'index_items_on_description_trgm',
              if_not_exists: true

    add_index :suppliers, :supplier_name, using: :gin,
              opclass: :gin_trgm_ops,
              name: 'index_suppliers_on_supplier_name_trgm',
              if_not_exists: true
  end

  def down
    remove_index :purchases, name: 'index_purchases_on_brief_description_trgm', if_exists: true
    remove_index :items,     name: 'index_items_on_product_code_trgm',          if_exists: true
    remove_index :items,     name: 'index_items_on_description_trgm',           if_exists: true
    remove_index :suppliers, name: 'index_suppliers_on_supplier_name_trgm',     if_exists: true

    disable_extension 'pg_trgm'
  end
end
