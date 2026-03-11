class CreateAcademicAccess < ActiveRecord::Migration[8.0]
  def change
    create_table :academic_accesses, primary_key: [:user_id, :cca_id, :role_name_id] do |t|
      t.references :user, foreign_key: false
      t.references :cca, foreign_key: false
      t.references :role_name, type: :string, foreign_key: false
      t.timestamp :revoked_at, null: true

      t.timestamps
    end
    add_index :academic_accesses, :revoked_at
  end
end
