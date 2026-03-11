class CreateStaffAccess < ActiveRecord::Migration[8.0]
  def change
    create_table :staff_accesses, primary_key: [:role, :user_id] do |t|
      t.string :role
      t.references :user, foreign_key: false
      t.timestamp :revoked_at, null: true
      t.timestamps
    end
    add_index :staff_accesses, :revoked_at
    add_index :staff_accesses, :role
  end
end
