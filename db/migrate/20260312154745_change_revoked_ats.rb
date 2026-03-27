# frozen_string_literal: true

class ChangeRevokedAts < ActiveRecord::Migration[8.0]
  def change
    add_column :training_modules, :discarded_at, :timestamp

    remove_column :assigned_trainings, :invalidated_at, :timestamp
    add_column :assigned_trainings, :discarded_at, :timestamp

    add_column :users, :discarded_at, :timestamp
    add_column :user_notifications, :discarded_at, :timestamp

    add_column :team_roles, :discarded_at, :timestamp

    remove_column :ccas, :removed_at, :timestamp
    add_column :ccas, :discarded_at, :timestamp

    remove_column :budgets, :removed_at, :timestamp
    add_column :budgets, :discarded_at, :timestamp

    remove_column :suppliers, :deleted_at, :timestamp
    add_column :suppliers, :discarded_at, :timestamp

    remove_column :items, :removed_at, :timestamp
    add_column :items, :discarded_at, :timestamp

    add_column :item_categories, :discarded_at, :timestamp
  end
end
