# frozen_string_literal: true

class CreateTeamRoles < ActiveRecord::Migration[8.0]
  def change
    create_table :team_roles, primary_key: :role_name, id: :string do |t|
      t.string :role_type
      t.timestamps
    end
  end
end
