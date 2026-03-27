# frozen_string_literal: true

class CreateItems < ActiveRecord::Migration[8.0]
  def change
    create_table :items do |t|
      t.string :product_code
      t.string :description
      t.string :product_url
      t.decimal :quantity
      t.decimal :unit_cost
      t.boolean :vat_included
      t.string :currency, default: 'GBP'
      t.timestamp :removed_at, null: true

      t.timestamps
    end
    add_index :items, :removed_at
  end
end
