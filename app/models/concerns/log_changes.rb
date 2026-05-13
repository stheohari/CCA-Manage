# frozen_string_literal: true

# Automatically creates audit log entries when a model is updated.
# Include this concern in any model that needs change tracking.
#
# For each changed attribute, creates a record in the corresponding log table
# (e.g. PurchaseLog for Purchase, ItemLog for Item, SupplierLog for Supplier).
# Skips timestamps and approval_step_id to avoid noise.
#
# Usage: set log_creator_id (and optionally log_comment) before saving.
#   purchase.log_creator_id = current_user.id
#   purchase.log_comment    = 'Reason for this change'
#   purchase.update!(purpose: 'New purpose')

module LogChanges
  extend ActiveSupport::Concern

  included do
    attr_accessor :log_creator_id, :log_comment

    after_update :create_change_logs
  end

  private

  def create_change_logs
    log_class = "#{self.class.name}Log".safe_constantize
    return unless log_class

    saved_changes.each do |attr_name, (old_val, new_val)|
      next if %w[updated_at created_at approval_step_id previous_requestor_id escalated_at escalated_by_id escalation_reason].include?(attr_name)

      foreign_key = "#{self.class.name.underscore}_id"
      case attr_name
      when FieldChangedPurchase::BUDGET_ID
        old_val = Budget.find_by!(id: old_val).cost_code
        new_val = Budget.find_by!(id: new_val).cost_code
      when FieldChangedPurchase::SUPPLIER_ID
        old_val = Supplier.find_by!(id: old_val).supplier_name
        new_val = Supplier.find_by!(id: new_val).supplier_name
      when FieldChangedPurchase::REQUESTOR_ID
        old_val = User.find_by(id: old_val)&.username || old_val
        new_val = User.find_by(id: new_val)&.username || new_val
      end

      log_attrs = {
        foreign_key => id,
        field_changed: attr_name,
        old_value: old_val.to_s,
        new_value: new_val.to_s,
        creator_id: log_creator_id
      }
      # Only set comment if the log class accepts it (PurchaseLog does after
      # migration 2; ItemLog / SupplierLog do not, keep them untouched).
      log_attrs[:comment] = log_comment if log_class.column_names.include?('comment')

      log_class.create!(log_attrs)
    end
  end
end
