# frozen_string_literal: true

class AddNotifiableToNotifications < ActiveRecord::Migration[8.0]
  def change
    add_reference :notifications, :notifiable, polymorphic: true, null: true, index: true
  end
end