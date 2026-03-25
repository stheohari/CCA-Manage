# frozen_string_literal: true

class CreateAcademicAccess < ActiveRecord::Migration[8.0]
  def change
    create_table :academic_accesses do |t|
      t.references :user, foreign_key: false
      t.references :cca, foreign_key: false
      t.references :role_name, type: :string, foreign_key: false
      t.timestamp :revoked_at, null: true

      t.timestamps
    end
    add_index :academic_accesses, :revoked_at
  end
end
