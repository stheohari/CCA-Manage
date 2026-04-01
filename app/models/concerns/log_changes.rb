# frozen_string_literal: true

module LogChanges
  extend ActiveSupport::Concern

  included do
    attr_accessor :log_creator_id
    after_update :create_change_logs
  end

  private

  def create_change_logs
    log_class = "#{self.class.name}Log".safe_constantize
    return unless log_class

    saved_changes.each do |attr_name, (old_val, new_val)|
      next if %w[updated_at created_at approval_step_id].include?(attr_name)

      foreign_key = "#{self.class.name.underscore}_id"
      case attr_name
      when FieldChangedPurchase::BUDGET_ID
        old_val = Budget.find_by!(id: old_val).cost_code
        new_val = Budget.find_by!(id: new_val).cost_code
      when FieldChangedPurchase::SUPPLIER_ID
        old_val = Supplier.find_by!(id: old_val).supplier_name
        new_val = Supplier.find_by!(id: new_val).supplier_name

      end
      log_class.create!(
        foreign_key => self.id,
        field_changed: attr_name,
        old_value: old_val.to_s,
        new_value: new_val.to_s,
        creator_id: self.log_creator_id
      )
    end
  end
end