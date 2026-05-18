# frozen_string_literal: true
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

# Tracks a training module assigned to a user.
# Composite primary key (training_id, user_id).
# completed_at is nil until staff marks it complete.
# Finance training completion is mandatory before a student can submit purchases.
# Records who assigned (creator_id) and who marked complete (marker_id).

class AssignedTraining < ApplicationRecord
  belongs_to :user
  belongs_to :training_module, foreign_key: :training_id
  belongs_to :creator, class_name: 'User', optional: true
  belongs_to :marker,  class_name: 'User', optional: true

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }
  scope :completed, -> { where.not(completed_at: nil) }
  scope :pending,   -> { where(completed_at: nil) }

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
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
