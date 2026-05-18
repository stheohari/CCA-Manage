# frozen_string_literal: true

class FixNotificationsPriorityDefault < ActiveRecord::Migration[8.0]
  def up
    change_column_default :notifications, :priority, 'medium'
  end

  def down
    change_column_default :notifications, :priority, 'not_urgent'
  end
end
