class RemoveDefaultFromAssignedTrainingsCompletedAt < ActiveRecord::Migration[8.0]
  def change
    change_column_default :assigned_trainings, :completed_at, from: -> { "CURRENT_TIMESTAMP" }, to: nil
  end
end
