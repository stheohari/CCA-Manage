# frozen_string_literal: true

class AddWithdrawnByIdToPurchases < ActiveRecord::Migration[8.0]
  def up
    add_reference :purchases, :withdrawn_by, foreign_key: { to_table: :users }

    execute <<~SQL.squish
      UPDATE purchases
      SET withdrawn_by_id = sub.reviewer_id
      FROM (
        SELECT DISTINCT ON (purchase_id) purchase_id, reviewer_id
        FROM approval_steps
        WHERE reviewer_action = 'withdraw'
          AND reviewer_id IS NOT NULL
        ORDER BY purchase_id, updated_at DESC
      ) AS sub
      WHERE purchases.id = sub.purchase_id
    SQL
  end

  def down
    remove_reference :purchases, :withdrawn_by, foreign_key: { to_table: :users }
  end
end
