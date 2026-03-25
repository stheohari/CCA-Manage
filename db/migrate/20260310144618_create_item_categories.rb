# frozen_string_literal: true

class CreateItemCategories < ActiveRecord::Migration[8.0]
  def change
    create_table :item_categories, primary_key: %i[item_id category] do |t|
      t.references :item, foreign_key: false
      t.string :category
      t.timestamps
    end
    add_index :item_categories, :category
  end
end
