# frozen_string_literal: true

class ChangeNotificationPriorityToThreeTier < ActiveRecord::Migration[8.0]
  def up
    execute "UPDATE notifications SET priority = 'high' WHERE priority = 'urgent'"
    execute "UPDATE notifications SET priority = 'medium' WHERE priority = 'not_urgent'"
    change_column_default :notifications, :priority, from: 'not_urgent', to: 'medium'
  end

  def down
    change_column_default :notifications, :priority, from: 'medium', to: 'not_urgent'
    execute "UPDATE notifications SET priority = 'urgent' WHERE priority = 'high'"
    execute "UPDATE notifications SET priority = 'not_urgent' WHERE priority = 'medium'"
    execute "UPDATE notifications SET priority = 'not_urgent' WHERE priority = 'low'"
  end
end
