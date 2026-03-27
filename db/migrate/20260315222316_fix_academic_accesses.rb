# frozen_string_literal: true

class FixAcademicAccesses < ActiveRecord::Migration[8.0]
  def change
    remove_column :academic_accesses, :role_name_id
    change_column_null :academic_accesses, :team_role_id, false
  end
end
