# frozen_string_literal: true
# A type of training that can be assigned to students.
# Examples: Finance Training (mandatory for purchase submission), Safety Training.
# Managed by system administrators. Uses soft-delete (discarded_at).
# Training assignments are tracked via AssignedTraining.
# == Schema Information
#
# Table name: training_modules
#
#  id            :bigint           not null, primary key
#  description   :string           not null
#  discarded_at  :datetime
#  title         :string           not null
#  training_type :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_training_modules_on_training_type  (training_type)
#
class TrainingModule < ApplicationRecord

  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

  has_many :assigned_trainings, foreign_key: :training_id, dependent: :restrict_with_error

  validates :title, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :training_type, presence: true, inclusion: { in: TrainingType::VALUES }
  validates :description, presence: true

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  # converts datetime to date for filtering
  ransacker :created_date, type: :date do
    Arel.sql('training_modules.created_at::date')
  end

  # gets the total number of users who have completed this training
  ransacker :total_trained, type: :integer do
    Arel.sql(<<-SQL.squish)
      (
        SELECT COUNT(*)
        FROM assigned_trainings
        WHERE assigned_trainings.training_id = training_modules.id
        AND assigned_trainings.discarded_at IS NULL
        AND assigned_trainings.completed_at IS NOT NULL
      )
    SQL
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[description title training_type created_at updated_at created_date total_trained]
  end

  # Count of users who have actually completed this training.
  # Used on the training module show page and the staff dashboard.
  #
  # @return [Integer]
  def total_trained
    assigned_trainings.active.completed.count
  end

  # The most recently completed assignment of this training.
  # Used to indicate when the training was last marked off.
  #
  # @return [AssignedTraining, nil]
  def last_used
    assigned_trainings.active.completed.order(updated_at: :desc).first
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
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Training was created",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {training: self.title}},
      effects: {training: self.id},
      data: {},
      )
  end

  def log_deleted
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Training was deleted",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "LOW",
      associated: {primary: {training: self.title}},
      effects: {training: self.id},
      data: {},
      )
  end

  def log_updated
    if saved_change_to_training_type?
      old_type, new_type = saved_change_to_training_type
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Training's type was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {training: self.title}},
        effects: {training: self.id},
        data: {training_type: {from: TrainingType.humanise(old_type), to: TrainingType.humanise(new_type)}},
        )
    end
    if saved_change_to_description?
      old_description, new_description = saved_change_to_description
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Training's description was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {training: self.title}},
        effects: {training: self.id},
        data: {training_description: {from: old_description, to: new_description}},
        )
    end
    if saved_change_to_title?
      old_title, new_title = saved_change_to_title
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Training's title was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {training: self.title}},
        effects: {training: self.id},
        data: {training_title: {from: old_title, to: new_title}},
        )
    end
  end

end
