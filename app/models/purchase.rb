# frozen_string_literal: true
# == Schema Information
#
# Table name: purchases
#
#  id                        :bigint           not null, primary key
#  brief_description         :string           not null
#  escalated_at              :datetime
#  escalation_reason         :string
#  priority_weighting        :integer          default(1), not null
#  purpose                   :string           not null
#  risk_assessment_url       :string
#  technical_file_url        :string
#  untrusted_supplier_reason :string
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  approval_step_id          :bigint
#  budget_id                 :bigint           not null
#  cca_id                    :bigint           not null
#  escalated_by_id           :bigint
#  previous_requestor_id     :bigint
#  requestor_id              :bigint           not null
#  supplier_id               :bigint           not null
#  withdrawn_by_id           :bigint
#
# Indexes
#
#  index_purchases_on_approval_step_id        (approval_step_id)
#  index_purchases_on_brief_description_trgm  (brief_description) USING gin
#  index_purchases_on_budget_id               (budget_id)
#  index_purchases_on_cca_id                  (cca_id)
#  index_purchases_on_escalated_by_id         (escalated_by_id)
#  index_purchases_on_previous_requestor_id   (previous_requestor_id)
#  index_purchases_on_priority_weighting      (priority_weighting)
#  index_purchases_on_requestor_id            (requestor_id)
#  index_purchases_on_supplier_id             (supplier_id)
#  index_purchases_on_withdrawn_by_id         (withdrawn_by_id)
#
# Foreign Keys
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (escalated_by_id => users.id)
#  fk_rails_...  (previous_requestor_id => users.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#  fk_rails_...  (withdrawn_by_id => users.id)
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (escalated_by_id => users.id)
#  fk_rails_...  (previous_requestor_id => users.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#  fk_rails_...  (withdrawn_by_id => users.id)

## A purchase request submitted by a student for their CCA.
# Tracks the request from submission through approval to ordering.
#
# The workflow is a state machine that uses two column together:
# stage (held on the linked ApprovalStep, see Stage enum) and
# reviewer_action (also on ApprovalStep, see ReviewerAction enum).
# current_step points to the active step.
#
# See TRANSITIONS for valid stage moves, submit! to start the flow,
# transition_to! for reviewer actions, withdraw!/takeover!/escalate!
# for the side actions, and editable_statuses/withdrawable_statuses/
# takeoverable_statuses for who can do what at each stage.
#
# Changes are recorded via the LogChanges concern into PurchaseLog rows.

class Purchase < ApplicationRecord
  # Valid stage transitions: from => [allowed next stages]
  TRANSITIONS = {
    Stage::REQUESTED          => [Stage::MEE_SAFETY_REVIEW],
    Stage::MEE_SAFETY_REVIEW  => [Stage::MEE_FINANCE_REVIEW, Stage::MEE_SAFETY_REVIEW],
    Stage::MEE_FINANCE_REVIEW => [Stage::ORDER_APPROVED, Stage::MEE_SAFETY_REVIEW,
                                  Stage::MEE_FINANCE_REVIEW],
    Stage::ORDER_APPROVED     => [Stage::ORDER_PLACED, Stage::MEE_FINANCE_REVIEW],
    Stage::ORDER_PLACED       => [],
    Stage::UNABLE_TO_ORDER    => [Stage::MEE_FINANCE_REVIEW]
  }.freeze

  # Actions that end the request (no new step created)
  TERMINAL_ACTIONS = %w[decline withdraw].freeze
  # Actions that keep the request at the same stage
  SAME_STAGE_ACTIONS = %w[request_more_info].freeze

  # Stages where a student can edit their request (REQ-20)
  def self.editable_statuses
    [Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW]
  end

  # Stages where an elevated student can take over another student's request (REQ-22)
  def self.takeoverable_statuses
    [Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW]
  end

  # Stages where a student can withdraw their request (REQ-21)
  def self.withdrawable_statuses
    [Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW, Stage::ORDER_APPROVED]
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[brief_description updated_at created_at created_at_date total_cost priority_weighting]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[cca active_items items budget supplier requestor current_step approval_steps]
  end

  include LogChanges

  # Audit callbacks
  after_create_commit :log_created
  after_update_commit :log_updated

  belongs_to :cca
  belongs_to :budget, optional: true
  belongs_to :supplier, optional: true
  belongs_to :requestor, class_name: 'User'
  belongs_to :previous_requestor, class_name: 'User', optional: true
  belongs_to :withdrawn_by, class_name: 'User', optional: true
  belongs_to :current_step, class_name: 'ApprovalStep', foreign_key: :approval_step_id, optional: true
  belongs_to :escalated_by, class_name: 'User', optional: true

  has_many :approval_steps, dependent: :destroy
  has_many :purchase_logs, dependent: :destroy
  has_many :items, dependent: :destroy
  has_many :item_logs, through: :items

  validates :brief_description, presence: true
  validates :purpose, presence: true

  # REQ-15A: Project Lead priority weighting is bounded 1..10
  MIN_PRIORITY_WEIGHTING = 1
  MAX_PRIORITY_WEIGHTING = 10

  validates :priority_weighting,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: MIN_PRIORITY_WEIGHTING,
              less_than_or_equal_to: MAX_PRIORITY_WEIGHTING
            }

  scope :open_or_recently_closed, -> {
    joins(:current_step).merge(ApprovalStep.open_or_recently_closed)
  }

  scope :completed, -> { 
    joins(:current_step).where(approval_steps: { stage: Stage::ORDER_PLACED }) 
  }

  # for filtering to work properly
  has_many :active_items, -> { where(discarded_at: nil) }, class_name: 'Item'

  scope :open_or_recently_closed_without_withdraw, -> {
    joins(:current_step).merge(ApprovalStep.open_or_recently_closed_without_withdraw)
  }

  # A translation of the method awaiting_student_response
  # The logic looks like this:
  # Get the approval step's purchase ID if the returned collection includes
  #   the purchase ID we are working with.
  # This collection is defined as such:
  # The most recent approval step on each purchase where the action is not nil 
  #   and is equal to request_more_info
  # After comparing this to our purchase ID we have a approval step.
  # If no purchase logs or item logs for our purchase were made after the step was, 
  #   we are waiting for an edit
  scope :awaiting_student_response, -> {
    latest_actioned_step_ids = ApprovalStep
                              .select('DISTINCT ON (purchase_id) id')
                              .where.not(reviewer_action: nil)
                              .order('purchase_id, created_at DESC')

    where(id: ApprovalStep.select(:purchase_id)
                          .where(id: latest_actioned_step_ids)
                          .where(reviewer_action: ReviewerAction::REQUEST_MORE_INFO)
                          .where(<<-SQL.squish)
      NOT EXISTS (
        SELECT 1 FROM purchase_logs
        WHERE purchase_logs.purchase_id = approval_steps.purchase_id
          AND purchase_logs.created_at > approval_steps.updated_at
      )
      AND NOT EXISTS (
        SELECT 1 FROM item_logs
        INNER JOIN items ON items.id = item_logs.item_id
        WHERE items.purchase_id = approval_steps.purchase_id
          AND item_logs.created_at > approval_steps.updated_at
      )
    SQL
    )
  }

  # converts datetime to date for filtering
  ransacker :created_at_date, type: :date do
    Arel.sql('purchases.created_at::date')
  end

  # gets the total cost of a purchase for filtering
  ransacker :total_cost do
    Arel.sql(<<-SQL.squish)
      (
        SELECT SUM(
          items.quantity * items.unit_cost * CASE
            WHEN items.vat_included = TRUE THEN 1.0
            ELSE 1.2
          END
        )
        FROM items
        WHERE items.purchase_id = purchases.id
        AND items.discarded_at IS NULL
      )
    SQL
  end

  def total_cost
    sum = 0
    items.active.each do |item|
      sum += item.quantity * item.unit_cost * (item.vat_included ? 1.0 : 1.2)
    end
    sum
  end

  # Returns the current stage from the linked approval step
  def current_stage
    current_step&.stage
  end

  # True when the most recent completed step at the current stage was a
  # request_more_info AND the student has not yet responded (no
  # purchase_logs or item_logs created after that step's updated_at).
  # Reviewers are blocked from acting until the student edits the request.
  def awaiting_student_response?
    return false unless current_step&.pending?
    last_completed = approval_steps
                     .completed
                     .where(stage: current_step.stage)
                     .order(created_at: :desc)
                     .first
    return false unless last_completed&.reviewer_action == ReviewerAction::REQUEST_MORE_INFO

    cutoff = last_completed.updated_at
    purchase_logs.where('purchase_logs.created_at > ?', cutoff).none? &&
      item_logs.where('item_logs.created_at > ?', cutoff).none?
  end

  # Returns true if the purchase has been terminally actioned (declined/withdrawn)
  def terminal?
    current_step&.reviewer_action.in?(TERMINAL_ACTIONS)
  end

  # Returns true if the purchase is declined
  def declined?
    current_step&.reviewer_action == ReviewerAction::DECLINE
  end

  # Returns true if the purchase is withdrawn
  def withdrawn?
    current_step&.reviewer_action == 'withdraw'
  end

  # Submit a new purchase request (REQ-09, REQ-26).
  # Creates the initial REQUESTED record and the first pending
  # MEE_SAFETY_REVIEW step.
  #
  # @param user [User] the requestor submitting the purchase
  # @return [void]
  # @raise [RuntimeError] if the purchase has already been submitted
  def submit!(user:)
    raise 'Purchase already submitted' if current_step.present?

    ApprovalStep.create!(
      purchase: self,
      stage: Stage::REQUESTED
    )
    safety_step = ApprovalStep.create!(
      purchase: self,
      stage: Stage::MEE_SAFETY_REVIEW
    )
    self.log_creator_id = user.id
    update!(approval_step_id: safety_step.id)
  end

  # Transition the purchase to the next stage (REQ-14, REQ-17).
  # Called by controller actions when a reviewer takes an action.
  #
  # For approve: next_stage must be the next stage in the workflow.
  # For decline: terminal, no new step created.
  # For request_more_info: stays at the same stage with a new pending step.
  # For send_to_previous_stage: next_stage is the stage to return to.
  #
  # @param next_stage [String, nil] the stage to move into (Stage enum)
  # @param reviewer [User] the user taking the action
  # @param action [String] one of ReviewerActions::VALUES
  # @param comment [String, nil] the reviewer's note for the audit trail
  # @raise [RuntimeError] if no current step, the step is already reviewed,
  #   the action is invalid, or the transition is not allowed.
  def transition_to!(next_stage:, reviewer:, action:, comment: nil)
    raise 'No current step' unless current_step.present?
    raise 'Current step already reviewed' if current_step.completed?
    raise "Invalid action: #{action}" unless ReviewerAction.valid?(action)

    ActiveRecord::Base.transaction do
      # Record the reviewer's action on the current step
      current_step.update!(
        reviewer_id: reviewer.id,
        reviewer_action: action,
        comment: comment
      )

      # Terminal actions (decline) — no new step
      return if TERMINAL_ACTIONS.include?(action)

      # Determine the actual next stage
      actual_next_stage = if SAME_STAGE_ACTIONS.include?(action)
                            current_step.stage
                          else
                            next_stage
                          end

      # Validate transition
      allowed = TRANSITIONS[current_step.stage] || []
      unless allowed.include?(actual_next_stage)
        raise "Invalid transition from #{current_step.stage} to #{actual_next_stage}"
      end

      # Create new pending step
      new_step = ApprovalStep.create!(
        purchase: self,
        stage: actual_next_stage
      )
      self.log_creator_id = reviewer.id
      update!(approval_step_id: new_step.id)
    end
  end

  # Withdraw a request before it is ordered. Soft closes the
  # purchase by stamping withdrawn_by and setting the current step's
  # action to withdraw. Approvers are not notified, and it cannot be
  # undone.
  #
  # @param user [User] the student withdrawing their request
  # @param comment [String, nil] optional brief reason for the withdrawal
  # @return [void]
  # @raise [RuntimeError] if the purchase is not in a withdrawable stage,
  #   or has already been withdrawn or declined
  def withdraw!(user:, comment: nil)
    raise 'Cannot withdraw' unless current_stage.in?(self.class.withdrawable_statuses)
    raise 'Already withdrawn' if current_step&.reviewer_action == ReviewerAction::WITHDRAW
    raise 'Already declined' if current_step&.reviewer_action == ReviewerAction::DECLINE

    ActiveRecord::Base.transaction do
      update_columns(withdrawn_by_id: user.id, updated_at: Time.current)

      if current_step.present?
        current_step.update_columns(
          reviewer_id: nil,
          reviewer_action: ReviewerAction::WITHDRAW,
          comment: comment,
          updated_at: Time.current
        )
      end
    end
  end

  # Elevated student takes over another student's request (REQ-22).
  # Updates requestor_id, preserves the previous requestor for the audit
  # trail, writes a PurchaseLog row with the reason via LogChanges, and
  # returns the displaced requestor's id so the caller can notify them.
  #
  # @param new_requestor [User] the elevated student taking the request over
  # @param comment [String] required reason for the takeover
  # @return [Integer] the id of the displaced (original) requestor
  # @raise [RuntimeError] if taking over your own request, the request is
  #   closed or completed, or no reason was given
  def takeover!(new_requestor:, comment:)
    raise 'Cannot take over your own request' if requestor_id == new_requestor.id
    raise 'Cannot take over a closed or completed request' unless current_stage.in?(self.class.takeoverable_statuses)
    raise 'A reason is required for takeover' if comment.blank?

    displaced_requestor_id = requestor_id

    ActiveRecord::Base.transaction do
      self.log_comment    = comment
      self.log_creator_id = new_requestor.id
      update!(
        requestor_id:          new_requestor.id,
        previous_requestor_id: previous_requestor_id || displaced_requestor_id
      )
    end

    displaced_requestor_id
  end

  # CCA Technician marks purchase as ordered (REQ-24).
  def mark_ordered!(user:)
    raise 'Can only order approved purchases' unless current_stage == Stage::ORDER_APPROVED

    transition_to!(
      next_stage: Stage::ORDER_PLACED,
      reviewer: user,
      action: ReviewerAction::APPROVE,
      comment: 'Order placed'
    )
  end

  def mark_unable_to_order!(user:, comment:)
    raise 'Can only mark approved purchases as unable to order' unless current_stage == Stage::ORDER_APPROVED

    transition_to!(
      next_stage: Stage::MEE_FINANCE_REVIEW,
      reviewer: user,
      action: ReviewerAction::UNABLE_TO_ORDER,
      comment: comment
    )
  end

  # Reviewer escalates the purchase to the CCA's Academic Leads (REQ-23).
  # Once escalated, the purchase cannot be re-escalated.
  # The workflow stage is unchanged; escalation is a side channel that
  # notifies named contacts via email without transitioning the request.
  # Writes a single PurchaseLog row so the timeline shows the event and
  # the reason.
  def escalate!(escalator:, comment:)
    raise 'A reason is required to escalate' if comment.blank?
    raise 'This request has already been escalated' if escalated?

    ActiveRecord::Base.transaction do
      update!(
        escalated_at:      Time.current,
        escalated_by_id:   escalator.id,
        escalation_reason: comment
      )
      purchase_logs.create!(
        field_changed: FieldChangedPurchase::ESCALATED,
        old_value:     'no',
        new_value:     'yes',
        creator_id:    escalator.id,
        comment:       comment
      )
    end
  end

  def escalated?
    escalated_at.present?
  end

  # Returns the User records who should receive the REQ-23 escalation email.
  # Combines the CCA's Academic Leads with the requestor and (if a takeover
  # has happened) the previous requestor, excluding excluding.
  def escalation_recipients(excluding: nil)
    candidates = cca.academic_leads.to_a
    candidates << requestor if requestor.present?
    candidates << previous_requestor if previous_requestor.present?
    candidates.uniq.reject { |u| u.id == excluding&.id }
  end

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Purchase has been created",
      actor_name: self.requestor&.username || "System",
      actor_type: self.requestor&.active_academic_accesses&.
        find_by(cca_id: self.cca_id)&.team_role&.role_type || "SYSTEM",
      actor_id: self.requestor_id,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
      effects: {user: self.requestor_id, cca: self.cca_id, purchase: self.id,
                supplier: self.supplier_id, budget: self.budget_id},
      data: {},
      )
  end

  # Yes, this is a very long function, but I believe it is most readable in its current
  # format, rather than splitting it into multiple subfunctions
  # It has the benefit of a consistent structure and formatting making it largely readable
  def log_updated
    if saved_change_to_purpose?
      old_purpose, new_purpose = saved_change_to_purpose
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase purpose was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: self.requestor_id, purchase: self.id},
        data: {purpose: {from: old_purpose, to: new_purpose}},
        )
    end

    if saved_change_to_brief_description?
      old_description, new_description = saved_change_to_brief_description
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase title was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: self.requestor_id, purchase: self.id},
        data: {description: {from: old_description, to: new_description}},
        )
    end

    if saved_change_to_risk_assessment_url?
      old_url, new_url = saved_change_to_risk_assessment_url
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase risk assessment was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: self.requestor_id, purchase: self.id},
        data: {risk_assessment: {from: old_url, to: new_url}},
        )
    end

    if saved_change_to_technical_file_url?
      old_url, new_url = saved_change_to_technical_file_url
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase technical file was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: self.requestor_id, purchase: self.id},
        data: {technical_file: {from: old_url, to: new_url}},
        )
    end

    if saved_change_to_untrusted_supplier_reason?
      old_reason, new_reason = saved_change_to_untrusted_supplier_reason
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase untrusted supplier reason was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: self.requestor_id, purchase: self.id, supplier: self.supplier_id},
        data: {untrusted_supplier_reason: {from: old_reason, to: new_reason}},
        )
    end

    if saved_change_to_supplier_id?
      old_supplier_id, new_supplier_id = saved_change_to_supplier_id
      suppliers = Supplier.where(id: [old_supplier_id, new_supplier_id]).index_by(&:id)
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase supplier was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: self.requestor_id, purchase: self.id, supplier: [old_supplier_id, new_supplier_id]},
        data: {supplier: {
          from: "#{suppliers[old_supplier_id].supplier_name} (#{suppliers[old_supplier_id].supplier_code})",
          to: "#{suppliers[new_supplier_id].supplier_name} (#{suppliers[new_supplier_id].supplier_code})"}}
        )
    end

    if saved_change_to_budget_id?
      old_budget_id, new_budget_id = saved_change_to_budget_id
      budgets = Budget.where(id: [old_budget_id, new_budget_id]).index_by(&:id)
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase budget was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: self.requestor_id, purchase: self.id, budget: [old_budget_id, new_budget_id]},
        data: {budget: {
          from: "#{budgets[old_budget_id].cost_code}",
          to: "#{budgets[new_budget_id].cost_code}"}}
      )
    end

    if saved_change_to_requestor_id?
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase was taken over",
        actor_name: self.requestor.username || "System",
        actor_type: self.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.requestor.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: [self.requestor_id, self.previous_requestor_id].compact, purchase: self.id},
        data: {requestor: {from: self.previous_requestor.username, to: self.requestor.username}},
        )
    end

    if saved_change_to_escalated_by_id?
      escalator_type = "SYSTEM"
      if self.escalated_by.user_type == UserType::ACADEMIC
        escalator_type = self.escalated_by&.active_academic_accesses&.first&.team_role&.role_type
      end
      if self.escalated_by.user_type == UserType::STAFF
        escalator_type = self.escalated_by.active_staff_accesses&.first&.role
      end
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Purchase was escalated",
        actor_name: self.escalated_by.username || "System",
        actor_type: escalator_type,
        actor_id: self.escalated_by&.id,
        action: "UPDATE",
        importance: "MEDIUM",
        associated: {primary: {purchase: self.brief_description}, cca: self.cca.title},
        effects: {user: [self.requestor_id, self.escalated_by_id].uniq, purchase: self.id},
        # presumed to only ever go from nil to value, can change
        data: {escalator: {from: nil, to: self.escalated_by_id}},
        )
    end
  end

end
