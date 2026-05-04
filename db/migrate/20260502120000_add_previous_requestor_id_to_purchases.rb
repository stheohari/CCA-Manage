# frozen_string_literal: true

class AddPreviousRequestorIdToPurchases < ActiveRecord::Migration[8.0]
  def change
    add_reference :purchases, :previous_requestor,
                  foreign_key: { to_table: :users },
                  null: true,
                  index: true
  end
end