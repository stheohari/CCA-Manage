# frozen_string_literal: true

class DropMemberships < ActiveRecord::Migration[8.0]
  def up
    drop_table :memberships, if_exists: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
