# frozen_string_literal: true

# Unifies custom and predefined categories into a single item_categories table.
#
# Before this migration:
#   - Predefined categories lived as rows in item_categories (validated against Category::VALUES)
#   - The single string column items.custom_category held one custom value per item
#
# After this migration:
#   - All categories (predefined + custom) live in item_categories, distinguished by `kind`
#   - items.custom_category is gone
#
# Backfill plan:
#   1. Every item with a non-blank custom_category gets a new (kind='custom') row.
#   2. The legacy 'other' predefined row is deleted when custom_category was set
#      (it was just a sentinel for the form) OR converted to a kind='custom' row
#      with the literal text 'Other' when custom_category was blank (preserves the
#      uncategorized signal).
#   3. Then drop items.custom_category and the now defunct Category::OTHER value
#      is cleared from the data layer.

class UnifyItemCategories < ActiveRecord::Migration[8.0]
  def up
    # 1. Add `kind` column with default for existing rows
    add_column :item_categories, :kind, :string, null: false, default: 'predefined'
    add_index :item_categories, :kind

    # 2. Backfill custom values from items.custom_category into item_categories
    say_with_time 'Backfilling custom_category values into item_categories' do
      execute(<<~SQL.squish)
        INSERT INTO item_categories (item_id, category, kind, created_at, updated_at)
        SELECT i.id,
               LEFT(TRIM(i.custom_category), 50),
               'custom',
               NOW(),
               NOW()
        FROM items i
        WHERE i.custom_category IS NOT NULL
          AND TRIM(i.custom_category) <> ''
        ON CONFLICT (item_id, category) DO NOTHING
      SQL
    end

    # 3a. Drop redundant 'other' predefined rows for items that now have a custom row
    say_with_time "Removing redundant 'other' predefined rows for items with custom values" do
      execute(<<~SQL.squish)
        DELETE FROM item_categories
        WHERE category = 'other'
          AND kind = 'predefined'
          AND item_id IN (
            SELECT id FROM items
            WHERE custom_category IS NOT NULL
              AND TRIM(custom_category) <> ''
          )
      SQL
    end

    # 3b. Convert remaining 'other' predefined rows (where custom_category was blank)
    #     into a kind='custom' row holding the literal 'Other' label.
    say_with_time "Converting unassociated 'other' predefined rows to kind='custom'" do
      execute(<<~SQL.squish)
        UPDATE item_categories
        SET category = 'Other', kind = 'custom', updated_at = NOW()
        WHERE category = 'other' AND kind = 'predefined'
      SQL
    end

    # 4. Drop the legacy column
    remove_column :items, :custom_category
  end

  def down
    add_column :items, :custom_category, :string

    # Best effort restore: collapse the first custom row per item back into the column
    say_with_time 'Collapsing first custom item_category back into items.custom_category' do
      execute(<<~SQL.squish)
        UPDATE items i
        SET custom_category = ic.category
        FROM (
          SELECT DISTINCT ON (item_id) item_id, category
          FROM item_categories
          WHERE kind = 'custom'
          ORDER BY item_id, created_at ASC
        ) ic
        WHERE ic.item_id = i.id
      SQL
    end

    # Remove the custom rows that we just rolled back into the column
    execute("DELETE FROM item_categories WHERE kind = 'custom'")

    remove_index :item_categories, :kind
    remove_column :item_categories, :kind
  end
end
