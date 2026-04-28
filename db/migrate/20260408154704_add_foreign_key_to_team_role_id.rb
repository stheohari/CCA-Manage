class AddForeignKeyToTeamRoleId < ActiveRecord::Migration[8.0]
  def change
    add_foreign_key :academic_accesses,  :team_roles, column: :team_role_id, on_delete: :nullify
  end
end
