# frozen_string_literal: true

class AddForeignKeys < ActiveRecord::Migration[8.0]
  def change
    add_foreign_key :user_notifications, :users, column: :receiver_id
    add_foreign_key :user_notifications, :notifications

    add_foreign_key :assigned_trainings, :training_modules, column: :training_id
    add_foreign_key :assigned_trainings, :users, column: :user_id
    add_reference :assigned_trainings, :marker, foreign_key: { to_table: :users }
    add_reference :assigned_trainings, :creator, foreign_key: { to_table: :users }

    add_foreign_key :staff_accesses, :users, column: :user_id

    add_reference :budgets, :cca, foreign_key: true

    add_reference :approval_steps, :reviewer, foreign_key: { to_table: :users }

    add_reference :budget_data, :budget, foreign_key: true, null: true
    add_reference :budget_data, :changer, foreign_key: { to_table: :users }

    add_foreign_key :item_categories, :items

    add_reference :purchase_logs, :purchase, foreign_key: true
    add_reference :purchase_logs, :creator, foreign_key: { to_table: :users }

    add_reference :purchases, :requestor, foreign_key: { to_table: :users }
    add_reference :purchases, :cca, foreign_key: true
    add_reference :purchases, :approval_step, foreign_key: true
    add_reference :purchases, :supplier, foreign_key: true
    add_reference :purchases, :budget, foreign_key: true

    add_foreign_key :academic_accesses, :users
    add_foreign_key :academic_accesses, :ccas
    add_foreign_key :academic_accesses, :team_roles, column: :role_name_id, primary_key: :role_name
    add_reference :academic_accesses, :assigned_by, foreign_key: { to_table: :users }

    add_reference :supplier_logs, :supplier, foreign_key: true
    add_reference :supplier_logs, :creator, foreign_key: { to_table: :users }

    add_reference :items, :purchase, foreign_key: true
    add_reference :item_logs, :item, foreign_key: true
    add_reference :item_logs, :purchase, foreign_key: true
    add_reference :item_logs, :creator, foreign_key: { to_table: :users }
  end
end
