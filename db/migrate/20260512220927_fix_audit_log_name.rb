class FixAuditLogName < ActiveRecord::Migration[8.0]
  def change
    rename_table :audit_log, :audit_logs
  end
end
