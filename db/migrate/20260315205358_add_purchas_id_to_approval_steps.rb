# frozen_string_literal: true

class AddPurchasIdToApprovalSteps < ActiveRecord::Migration[8.0]
  def change
    add_reference :approval_steps, :purchase_id, foreign_key: { to_table: :purchases }, index: true
  end
end
