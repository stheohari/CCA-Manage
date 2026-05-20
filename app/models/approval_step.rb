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

  # Audit callbacks
  after_create_commit :log_created
  after_update_commit :log_updated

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

  def log_created
    # check to see if the stage we were just on is the same stage
    previous_step = ApprovalStep.where(purchase_id: self.purchase_id).where('id < ?', self.id).order(id: :desc).first
    return if previous_step&.stage == self.stage

    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Purchase advanced to stage #{Stage.humanise(self.stage)}",
      actor_name: "System",
      actor_type: "SYSTEM",
      actor_id: nil,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {purchase: self.purchase.brief_description}, cca: self.purchase.cca.title},
      effects: { purchase: self.purchase_id },
      data: {},
    )
  end

  def log_updated
    return unless saved_change_to_reviewer_action?
    # reviewer_action is assumed to go nil -> state
    if self.reviewer_action == ReviewerAction::APPROVE
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase was approved",
        actor_name: self.reviewer&.username || "System",
        actor_type: self.reviewer&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: self.reviewer&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.purchase.brief_description}, cca: self.purchase.cca.title, stage: Stage.humanise(self.stage)},
        effects: { purchase: self.purchase_id },
        data: {comment: self.comment}.compact_blank,
      )
    end

    if self.reviewer_action == ReviewerAction::DECLINE
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase was declined",
        actor_name: self.reviewer&.username || "System",
        actor_type: self.reviewer&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: self.reviewer&.id,
        action: "DELETE",
        importance: "LOW",
        associated: {primary: {purchase: self.purchase.brief_description}, cca: self.purchase.cca.title, stage: Stage.humanise(self.stage)},
        effects: { purchase: self.purchase_id },
        data: {comment: self.comment}.compact_blank,
      )
    end

    if self.reviewer_action == ReviewerAction::REQUEST_MORE_INFO
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase required additional information",
        actor_name: self.reviewer&.username || "System",
        actor_type: self.reviewer&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: self.reviewer&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.purchase.brief_description}, cca: self.purchase.cca.title, stage: Stage.humanise(self.stage)},
        effects: { purchase: self.purchase_id },
        data: {comment: self.comment}.compact_blank,
        )
    end

    if self.reviewer_action == ReviewerAction::SEND_TO_PREVIOUS_STAGE
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase was sent to a previous stage",
        actor_name: self.reviewer&.username || "System",
        actor_type: self.reviewer&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: self.reviewer&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.purchase.brief_description}, cca: self.purchase.cca.title, stage: Stage.humanise(self.stage)},
        effects: { purchase: self.purchase_id },
        data: {comment: self.comment}.compact_blank,
        )
    end

    if self.reviewer_action == ReviewerAction::WITHDRAW
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase was withdrawn",
        actor_name: self.purchase&.requestor&.username || "System",
        actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.purchase&.requestor&.id,
        action: "DELETE",
        importance: "LOW",
        associated: {primary: {purchase: self.purchase.brief_description}, cca: self.purchase.cca.title, stage: Stage.humanise(self.stage)},
        effects: { purchase: self.purchase_id },
        data: {comment: self.comment}.compact_blank,
        )
    end

    if self.reviewer_action == ReviewerAction::UNABLE_TO_ORDER
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase was unable to be ordered",
        actor_name: self.reviewer&.username || "System",
        actor_type: self.reviewer&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: self.reviewer&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.purchase.brief_description}, cca: self.purchase.cca.title},
        effects: { purchase: self.purchase_id },
        data: {comment: self.comment}.compact_blank,
        )
    end
  end
end
