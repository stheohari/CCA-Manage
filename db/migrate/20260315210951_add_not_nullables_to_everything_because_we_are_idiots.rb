# frozen_string_literal: true

class AddNotNullablesToEverythingBecauseWeAreIdiots < ActiveRecord::Migration[8.0]
  def change
    change_column_null :training_modules, :title, false
    change_column_null :training_modules, :description, false

    change_column_null :assigned_trainings, :completed_at, false
    change_column_null :assigned_trainings, :marker_id, false
    change_column_null :assigned_trainings, :creator_id, false

    change_column_null :staff_accesses, :role, false
    rename_column :staff_accesses, :assigned_by_id_id, :assigned_by_id
    change_column_null :staff_accesses, :assigned_by_id, false
    change_column_null :staff_accesses, :user_id, false

    remove_foreign_key :academic_accesses, :team_roles

    remove_column :team_roles, :role_name, :string
    add_column :team_roles, :id, :primary_key
    add_column :team_roles, :role_name, :string

    change_column_null :team_roles, :role_type, false
    change_column_null :team_roles, :role_name, false

    change_column_null :academic_accesses, :assigned_by_id, false
    change_column_null :academic_accesses, :user_id, false
    change_column_null :academic_accesses, :cca_id, false
    change_column_null :academic_accesses, :role_name_id, false
    add_column :academic_accesses, :team_role_id, :bigint

    change_column_null :ccas, :description, false
    change_column_null :ccas, :title, false
    change_column_null :ccas, :risk_assessment_url, false

    change_column_null :budgets, :cost_code, false
    change_column_null :budgets, :budget_type, false
    change_column_null :budgets, :cca_id, false

    change_column_null :budget_data, :budget, false
    change_column_null :budget_data, :budget_id, false

    change_column_null :users, :email, false
    change_column_null :users, :first_name, false
    change_column_null :users, :surname, false
    change_column_null :users, :username, false
    change_column_null :users, :user_type, false

    change_column_null :notifications, :message, false
    change_column_null :notifications, :title, false

    change_column_null :purchases, :brief_description, false
    change_column_null :purchases, :purpose, false
    change_column_null :purchases, :budget_id, false
    change_column_null :purchases, :cca_id, false
    change_column_null :purchases, :requestor_id, false
    change_column_null :purchases, :supplier_id, false

    change_column_null :suppliers, :supplier_code, false
    change_column_null :suppliers, :supplier_name, false
    change_column_null :suppliers, :trusted, false

    change_column_null :supplier_logs, :field_changed, false
    change_column_null :supplier_logs, :new_value, false
    change_column_null :supplier_logs, :old_value, false
    change_column_null :supplier_logs, :creator_id, false
    change_column_null :supplier_logs, :supplier_id, false

    change_column_null :item_logs, :field_changed, false
    change_column_null :item_logs, :new_value, false
    change_column_null :item_logs, :old_value, false
    change_column_null :item_logs, :item_id, false
    change_column_null :item_logs, :creator_id, false

    change_column_null :approval_steps, :reviewer_id, false
    change_column_null :approval_steps, :stage, false
    change_column_null :approval_steps, :reviewer_action, false
    rename_column :approval_steps, :purchase_id_id, :purchase_id
    change_column_null :approval_steps, :purchase_id, false

    change_column_null :purchase_logs, :field_changed, false
    change_column_null :purchase_logs, :new_value, false
    change_column_null :purchase_logs, :old_value, false
    change_column_null :purchase_logs, :creator_id, false
    change_column_null :purchase_logs, :purchase_id, false

    change_column_null :items, :description, false
    change_column_null :items, :product_code, false
    change_column_null :items, :product_url, false
    change_column_null :items, :quantity, false
    change_column_null :items, :unit_cost, false
    change_column_null :items, :vat_included, false
    change_column_null :items, :purchase_id, false
  end
end
