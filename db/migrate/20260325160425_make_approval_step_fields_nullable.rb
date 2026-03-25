class MakeApprovalStepFieldsNullable < ActiveRecord::Migration[8.0]
  def change
    change_column_null :approval_steps, :reviewer_action, true
    change_column_null :approval_steps, :reviewer_id, true
  end
end
