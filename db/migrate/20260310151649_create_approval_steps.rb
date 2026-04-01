# frozen_string_literal: true

class CreateApprovalSteps < ActiveRecord::Migration[8.0]
  def change
    create_table :approval_steps do |t|
      t.string :stage
      t.string :reviewer_action
      t.string :comment, null: true

      t.timestamps
    end
    add_index :approval_steps, :stage
    add_index :approval_steps, :reviewer_action
  end
end
