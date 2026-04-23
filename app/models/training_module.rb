# frozen_string_literal: true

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

# A type of training that can be assigned to students.
# Examples: Finance Training (mandatory for purchase submission), Safety Training.
# Managed by system administrators. Uses soft-delete (discarded_at).
# Training assignments are tracked via AssignedTraining.

class TrainingModule < ApplicationRecord
  has_many :assigned_trainings, foreign_key: :training_id, dependent: :restrict_with_error

  validates :title, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :training_type, presence: true, inclusion: { in: TrainingType::VALUES }
  validates :description, presence: true

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def self.ransackable_attributes(_auth_object = nil)
    %w[description title training_type created_at updated_at]
  end
  
  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
