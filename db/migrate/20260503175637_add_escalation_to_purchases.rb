# frozen_string_literal: true

class AddEscalationToPurchases < ActiveRecord::Migration[8.0]
  def change
    add_column :purchases, :escalated_at, :datetime
    add_reference :purchases, :escalated_by,
                  foreign_key: { to_table: :users },
                  null: true,
                  index: true
    add_column :purchases, :escalation_reason, :string
  end
end
