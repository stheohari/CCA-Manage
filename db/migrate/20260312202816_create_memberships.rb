# frozen_string_literal: true

class CreateMemberships < ActiveRecord::Migration[8.0]
  def change
    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :cca,  null: false, foreign_key: true
      t.string     :role_name_id
      t.references :assigned_by, foreign_key: { to_table: :users }
      t.datetime   :revoked_at, precision: nil
      t.timestamps
    end

    add_index :memberships, :user_id, unique: true,
              where: 'revoked_at IS NULL',
              name: 'index_memberships_on_active_user'
    add_index :memberships, :revoked_at
    add_foreign_key :memberships, :team_roles,
                    column: :role_name_id, primary_key: :role_name
  end
end
