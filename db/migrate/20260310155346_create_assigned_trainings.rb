class CreateAssignedTrainings < ActiveRecord::Migration[8.0]
  def change
    create_table :assigned_trainings, primary_key: [:training_id, :user_id] do |t|
      t.references :training, foreign_key: false
      t.references :user, foreign_key: false
      t.timestamp :completed_at, default: -> { 'CURRENT_TIMESTAMP' }
      t.timestamp :invalidated_at, null: true

      t.timestamps
    end
    add_index :assigned_trainings, :invalidated_at
  end
end
