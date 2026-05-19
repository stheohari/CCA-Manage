class FixAuditLogNullable < ActiveRecord::Migration[8.0]
  def change
    change_column_null :audit_logs, :actor_id, true
  end
end
