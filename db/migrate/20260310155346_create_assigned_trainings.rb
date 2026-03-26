# frozen_string_literal: true

class CreateAssignedTrainings < ActiveRecord::Migration[8.0]
  def change
    create_table :assigned_trainings, primary_key: %i[training_id user_id] do |t|
      t.references :training, foreign_key: false
      t.references :user, foreign_key: false
      t.datetime :completed_at
      t.datetime :invalidated_at

      t.timestamps
    end
    add_index :assigned_trainings, :invalidated_at
  end
end
