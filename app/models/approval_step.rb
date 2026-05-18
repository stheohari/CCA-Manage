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

# Represents a single step in the purchase approval workflow.
# Each purchase has many approval steps, forming a chronological audit trail.
# The purchase's current_step points to the latest pending step.
#
# A step is "pending" when reviewer_action is nil (awaiting review).
# A step is "completed" when a reviewer has taken an action.
#
# See Stage enum for valid stages, ReviewerAction enum for valid actions.

class ApprovalStep < ApplicationRecord
  def self.ransackable_attributes(_auth_object = nil)
    %w[stage reviewer_action created_at updated_at]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[purchase reviewer]
  end

  belongs_to :purchase
  belongs_to :reviewer, class_name: 'User', foreign_key: :reviewer_id, optional: true
  validates :stage, presence: true, inclusion: { in: Stage.values }
  validates :reviewer_action, inclusion: { in: ReviewerAction.values }, allow_nil: true

  scope :pending,         -> { where(reviewer_action: nil) }
  scope :pending_without_awaiting_response, -> { where(reviewer_action: nil).and(where()) }
  scope :completed,       -> { where.not(reviewer_action: nil) }
  scope :terminal_action, -> { where(reviewer_action: Purchase::TERMINAL_ACTIONS) }
  scope :terminal_stage,  -> { where(stage: Stage::ORDER_PLACED) }
  scope :terminal_action_without_withdraw, -> { where(reviewer_action: ReviewerAction::DECLINE)}


  scope :open_request, -> { 
    where.not(reviewer_action: Purchase::TERMINAL_ACTIONS)
         .or(pending)
         .where.not(stage: Stage::ORDER_PLACED) 
  }

  scope :open_or_recently_closed, -> { 
    open_request.or(
      terminal_action.or(terminal_stage).where(updated_at: 7.days.ago..)
    ) 
  }
  scope :open_or_recently_closed_without_withdraw, -> {
    open_request.or(
      terminal_action_without_withdraw.or(terminal_stage).where(updated_at: 7.days.ago..)
    )
  }

  scope :reviewer_present, -> { where.not(reviewer: nil) }

  # custom attribute that allows ransack to filter by stage AND reviewer_action!
  ransacker :computed_status do
    Arel.sql(<<-SQL.squish)
      CASE 
        WHEN approval_steps.reviewer_action IS NOT NULL THEN approval_steps.reviewer_action
        WHEN approval_steps.stage = 'order_approved' THEN 'approved_status'
        WHEN approval_steps.stage = 'order_placed' THEN 'placed_status'
        ELSE 'pending_review'
      END
    SQL
  end

  # Searchable attributes of the approval steps table
  def self.ransackable_attributes(_auth_object = nil)
    %w[stage reviewer_action computed_status]
  end

  # True while this step is still waiting on a reviewer decision.
  # A pending step means the purchase is sitting at this stage for review.
  #
  # @return [Boolean]
  def pending?
    reviewer_action.nil?
  end

  # True once a reviewer has actioned this step (approve, decline,
  # request more info, and so on), so the purchase has moved past it.
  #
  # @return [Boolean]
  def completed?
    reviewer_action.present?
  end
end
