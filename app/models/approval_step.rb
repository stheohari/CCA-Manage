# frozen_string_literal: true

# == Schema Information
#
# Table name: approval_steps
#
#  id              :bigint           not null, primary key
#  comment         :string
#  reviewer_action :string
#  stage           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  purchase_id     :bigint           not null
#  reviewer_id     :bigint
#
# Indexes
#
#  index_approval_steps_on_purchase_id      (purchase_id)
#  index_approval_steps_on_reviewer_action  (reviewer_action)
#  index_approval_steps_on_reviewer_id      (reviewer_id)
#  index_approval_steps_on_stage            (stage)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#  fk_rails_...  (reviewer_id => users.id)
#
class ApprovalStep < ApplicationRecord
  belongs_to :purchase
  belongs_to :reviewer, class_name: 'User', optional: true

  validates :stage, presence: true, inclusion: { in: Stage.values }
  validates :reviewer_action, inclusion: { in: ReviewerAction.values }, allow_nil: true

  scope :pending,   -> { where(reviewer_action: nil) }
  scope :completed, -> { where.not(reviewer_action: nil) }

  # Searchable attributes of the approval steps table
  def self.ransackable_attributes(_auth_object = nil)
    %w[stage]
  end

  def pending?
    reviewer_action.nil?
  end

  def completed?
    reviewer_action.present?
  end
end
