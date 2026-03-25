# frozen_string_literal: true

class CreateNotifications < ActiveRecord::Migration[8.0]
  def change
    create_table :notifications do |t|
      t.string :title
      t.string :message
      t.boolean :cleared, default: false

      t.timestamps
    end
  end
end
