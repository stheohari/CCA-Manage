# frozen_string_literal: true

class CreateUserNotifications < ActiveRecord::Migration[8.0]
  def change
    create_table :user_notifications, primary_key: %i[receiver_id notification_id] do |t|
      t.references :receiver, foreign_key: false
      t.references :notification, foreign_key: false
      t.timestamps
    end
  end
end
