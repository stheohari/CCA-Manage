# frozen_string_literal: true

# == Schema Information
#
# Table name: purchases
#
#  id                        :bigint           not null, primary key
#  brief_description         :string           not null
#  purpose                   :string           not null
#  risk_assessment_url       :string
#  technical_file_url        :string
#  untrusted_supplier_reason :string
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  approval_step_id          :bigint
#  budget_id                 :bigint           not null
#  cca_id                    :bigint           not null
#  requestor_id              :bigint           not null
#  supplier_id               :bigint           not null
#
# Indexes
#
#  index_purchases_on_approval_step_id  (approval_step_id)
#  index_purchases_on_budget_id         (budget_id)
#  index_purchases_on_cca_id            (cca_id)
#  index_purchases_on_requestor_id      (requestor_id)
#  index_purchases_on_supplier_id       (supplier_id)
#
# Foreign Keys
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#
class Purchase < ApplicationRecord
  # Valid stage transitions: from => [allowed next stages]
  TRANSITIONS = {
    Stage::REQUESTED          => [Stage::MEE_SAFETY_REVIEW],
    Stage::MEE_SAFETY_REVIEW  => [Stage::MEE_FINANCE_REVIEW, Stage::MEE_SAFETY_REVIEW],
    Stage::MEE_FINANCE_REVIEW => [Stage::ORDER_APPROVED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW],
    Stage::ORDER_APPROVED     => [Stage::ORDER_PLACED],
    Stage::ORDER_PLACED       => []
  }.freeze

  # Actions that end the request (no new step created)
  TERMINAL_ACTIONS = %w[decline withdraw].freeze

  # Actions that keep the request at the same stage
  SAME_STAGE_ACTIONS = %w[request_more_info].freeze

  def self.editable_statuses
    [Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW]
  end

  def self.withdrawable_statuses
    [Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW, Stage::ORDER_APPROVED]
  end

  # Searchable attributes of the purchases table
  def self.ransackable_attributes(_auth_object = nil)
    %w[brief_description updated_at created_at created_at_date]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(_auth_object = nil)
    %w[cca budget supplier requestor current_step approval_steps]
  end

  include LogChanges

  belongs_to :cca
  belongs_to :budget, optional: true
  belongs_to :supplier, optional: true
  belongs_to :requestor, class_name: 'User'
  belongs_to :current_step, class_name: 'ApprovalStep', foreign_key: :approval_step_id, optional: true

  has_many :approval_steps
  has_many :purchase_logs
  has_many :items
  has_many :item_logs, through: :items
  has_many :purchase_logs

  validates :brief_description, presence: true
  validates :purpose, presence: true

  scope :open_or_recently_closed, -> {
    joins(:current_step).merge(ApprovalStep.open_or_recently_closed)
  }

  # converts datetime to date for filtering
  ransacker :created_at_date, type: :date do
    Arel.sql('purchases.created_at::date')
  end

  # Returns the current stage from the linked approval step
  def current_stage
    current_step&.stage
  end

  # Returns true if the purchase is at a terminal state
  def terminal?
    current_step&.reviewer_action.in?(TERMINAL_ACTIONS)
  end

  # Submit a new purchase request (creates first approval step)
  def submit!(user:)
    raise 'Purchase already submitted' if current_step.present?

    step = ApprovalStep.create!(
      purchase: self,
      stage: Stage::REQUESTED
    )
    self.log_creator_id = user.id
    update!(approval_step_id: step.id)
  end

  # Transition the purchase to the next stage
  # Called by controllers when a reviewer takes action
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

  # Student withdraws their request
  # Uses update_columns to bypass ApprovalStep reviewer_action validation,
  # since 'withdraw' is a student action, not a reviewer action
  def withdraw!(user:, comment: nil)
    raise 'Cannot withdraw' unless current_stage.in?(self.class.withdrawable_statuses)

    ActiveRecord::Base.transaction do
      if current_step.present?
        current_step.update_columns(
          reviewer_id: user.id,
          reviewer_action: 'withdraw',
          comment: comment,
          updated_at: Time.current
        )
      end
    end
  end
end
