# frozen_string_literal: true

module LogChanges
  extend ActiveSupport::Concern

  included do
    # 1. Create a virtual attribute to hold the user ID doing the updating
    attr_accessor :log_creator_id
    after_update :create_change_logs
  end

  private

  def create_change_logs
    log_class = "#{self.class.name}Log".safe_constantize
    return unless log_class

    saved_changes.each do |attr_name, (old_val, new_val)|
      next if %w[updated_at created_at].include?(attr_name)

      foreign_key = "#{self.class.name.underscore}_id"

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