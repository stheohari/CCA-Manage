# frozen_string_literal: true

class AddAssignedById < ActiveRecord::Migration[8.0]
  def change
    add_reference :staff_accesses, :assigned_by_id, foreign_key: { to_table: :users }
  end
end
