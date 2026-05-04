# frozen_string_literal: true

class AddCommentToPurchaseLogs < ActiveRecord::Migration[8.0]
  def change
    add_column :purchase_logs, :comment, :string
  end
end
