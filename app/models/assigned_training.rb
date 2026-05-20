# frozen_string_literal: true
# Tracks a training module assigned to a user.
# Composite primary key (training_id, user_id).
# completed_at is nil until staff marks it complete.
# Finance training completion is mandatory before a student can submit purchases.
# Records who assigned (creator_id) and who marked complete (marker_id).
# == Schema Information
#
# Table name: assigned_trainings
#
#  completed_at :datetime
#  discarded_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :bigint           not null
#  marker_id    :bigint
#  training_id  :bigint           not null, primary key
#  user_id      :bigint           not null, primary key
#
# Indexes
#
#  index_assigned_trainings_on_creator_id   (creator_id)
#  index_assigned_trainings_on_marker_id    (marker_id)
#  index_assigned_trainings_on_training_id  (training_id)
#  index_assigned_trainings_on_user_id      (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (marker_id => users.id)
#  fk_rails_...  (training_id => training_modules.id)
#  fk_rails_...  (user_id => users.id)
#
class AssignedTraining < ApplicationRecord

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

  belongs_to :user
  belongs_to :training_module, foreign_key: :training_id
  belongs_to :creator, class_name: 'User', optional: true
  belongs_to :marker, class_name: 'User', optional: true

  scope :active, -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }
  scope :completed, -> { where.not(completed_at: nil) }
  scope :pending, -> { where(completed_at: nil) }

  # converts datetime to date for filtering
  ransacker :allocated_at_date, type: :date do
    Arel.sql('assigned_trainings.created_at::date')
  end
  ransacker :completed_at_date, type: :date do
    Arel.sql('assigned_trainings.completed_at::date')
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[completed_at created_at updated_at completed_at_date allocated_at_date]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[marker creator training_module user]
  end

  # True once the training has been signed off (completed_at is set).
  #
  # @return [Boolean]
  def completed?
    completed_at.present?
  end

  # Mark this training as complete. Sets completed_at to now and records
  # who signed it off.
  #
  # @param marked_by [User] the staff member marking the training complete
  # @return [Boolean] true if the update saved
  def mark_complete!(marked_by:)
    update!(completed_at: Time.current, marker_id: marked_by.id)
  end

  def destroy
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def log_created
    if self.completed?
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "User was assigned a completed training",
        actor_name: self.creator.username || "System",
        actor_type: self.creator.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: self.creator.id,
        action: "CREATE",
        importance: "MEDIUM",
        associated: {primary: {user: self.user.username}, training: self.training_module.title},
        # you should be able to find this log by both the user assigned and the marker
        effects: { training: training_id, user: [self.user_id, self.marker_id] },
        data: {},
      )
    else
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "User was assigned training to complete",
        actor_name: self.creator.username || "System",
        actor_type: self.creator.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: self.creator.id,
        action: "CREATE",
        importance: "LOW",
        associated: {primary: {user: self.user.username}, training: self.training_module.title},
        effects: { training: training_id, user: self.user_id },
        data: {},
      )
    end
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "User's training was removed",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "LOW",
      associated: {primary: {user: self.user.username}, training: self.training_module.title},
      effects: { training: training_id, user: self.user_id },
      data: {},
    )
  end

  def log_updated
    return unless saved_change_to_completed_at?
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "User's training was marked as completed",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "UPDATE",
      importance: "MEDIUM",
      associated: {primary: {user: self.user.username}, marker: self.marker&.username, training: self.training_module.title},
      effects: { training: training_id, user: [user_id, marker_id]},
      data: {},
    )
  end
end
