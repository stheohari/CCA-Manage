# frozen_string_literal: true

class AddNotificationPriority < ActiveRecord::Migration[8.0]
  def change
    add_column :notifications, :priority, :string, null: false, default: Priority::NOT_URGENT
  end
end
