# frozen_string_literal: true

class RemoveDefaultFromAssignedTrainingsCompletedAt < ActiveRecord::Migration[8.0]
  def change
    change_column_default :assigned_trainings, :completed_at, from: -> { 'CURRENT_TIMESTAMP' }, to: nil
    change_column_null :assigned_trainings, :completed_at, true
    change_column_null :assigned_trainings, :marker_id, true
  end
end
