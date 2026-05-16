class AddAssociatedToAuditLog < ActiveRecord::Migration[8.0]
  def change
    add_column :audit_logs, :associated, :jsonb, default: {}
  end
end
