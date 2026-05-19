# frozen_string_literal: true

# == Schema Information
#
# Table name: budgets
#
#  id             :bigint           not null, primary key
#  budget_type    :string           not null
#  cost_code      :string           not null
#  discarded_at   :datetime
#  purpose        :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  budget_data_id :bigint
#  cca_id         :bigint           not null
#
# Indexes
#
#  index_budgets_on_budget_data_id  (budget_data_id)
#  index_budgets_on_cca_id          (cca_id)
#  index_budgets_on_cost_code       (cost_code) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (budget_data_id => budget_data.id)
#  fk_rails_...  (cca_id => ccas.id)
#

# A budget code allocated to a CCA. Can be a cost centre (6-digit faculty code)
# or an X-account (donated money, format X/016634-12).
#
# Total CCA budget = sum of all budget codes allocated to that CCA.
# X-accounts may have spending restrictions stored in the purpose field.
# Budget history is tracked via BudgetDatum records.

class Budget < ApplicationRecord

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated


  belongs_to :cca
  has_many :budget_data
  has_many :purchases

  validates :cost_code, presence: true, uniqueness: true
  validates :budget_type, presence: true, inclusion: { in: BudgetType::VALUES }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  # loads :budget_data so callers iterating budgets can read
  # #current_value without firing one query per budget. Pair with
  # Budget#current_value below for the "what is this budget worth
  # right now" answer.
  scope :with_current_value, -> { includes(:budget_data) }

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

  # "current value" reader. Returns the value held in the
  # most recently created BudgetDatum, or BigDecimal('0') if none exists.
  # Every consumer that needs a budget's current allocation should go through
  # this method (or BudgetDecorator#current_value) so the dashboard, the
  # purchase form, the CCA total, and the PDF cannot drift apart again.
  #
  # @return [BigDecimal] the current allocation, or 0 if no datum exists
  def current_value
    current_value_record&.value || BigDecimal('0')
  end

  # The BudgetDatum that backs #current_value. Exposed so callers that need
  # the comment/changer/created_at metadata (e.g. activity feeds) can reach it
  # without rolling their own ordering.
  #
  # @return [BudgetDatum, nil] the latest datum, or nil if none exists
  def current_value_record
    budget_data.max_by(&:id)
  end

  # Records a new allocation for this budget by creating a fresh
  # BudgetDatum and pointing the budget at it. This is the only way the
  # headline budget figure changes (purchases never touch it). The
  # comment explains why finance changed the figure, for the audit trail.
  #
  # @param updated_budget_amount [Numeric] the new allocation value
  # @param changed_by_id [Integer] the finance user making the change
  # @param comment [String] reason for the change, shown in activity feeds
  # @return [BudgetDatum] the newly created datum
  def update_budget(updated_budget_amount, changed_by_id, comment)
    new_datum = BudgetDatum.create!(
      value: updated_budget_amount,
      comment: comment,
      budget_id: id,
      changer_id: changed_by_id
    )
    # Keep budgets.budget_data_id in sync with the reader so
    # FK-based readers (notably the dashboard's INNER JOIN) return the same
    # value as Budget#current_value. Without this, the FK froze at the
    # initial datum and the three readers drifted apart.
    update!(budget_data_id: new_datum.id)
    new_datum
  end

  # Creates a new Budget plus its initial BudgetDatum and links the FK
  # so #current_value works straight away. Use this factory rather than
  # calling Budget.create! directly so the value history is set up.
  #
  # @param cost_code [String] the budget code (six-digit cost centre of X/...)
  # @param budget_type [String] one of BudgetType::VALUES
  # @param cca_id [Integer] the owning CCA
  # @param initial_budget_amount [Numeric] starting allocation
  # @param created_by_id [Integer] the user who allocated the budget
  # @param purpose [String, nil] spending restriction text for X accounts
  # @return [Budget] the persisted budget with its initial datum linked
  def self.create_budget(cost_code, budget_type, cca_id, initial_budget_amount, created_by_id, purpose)
    new_budget = Budget.create!(
      cca_id: cca_id,
      budget_type: budget_type,
      purpose: purpose,
      cost_code: cost_code
    )
    budget_data = BudgetDatum.create!(
      value: initial_budget_amount,
      comment: nil,
      budget_id: new_budget.id,
      changer_id: created_by_id
    )
    new_budget.update!(budget_data_id: budget_data.id)
    new_budget
  end

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Budget was created",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "CREATE",
      importance: "MEDIUM",
      associated: {primary: {budget: cost_code}, cca: self.cca.title},
      effects: {budget: self.id, cca: self.cca.id},
      data: {},
      )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Budget was deleted",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "MEDIUM",
      associated: {primary: {budget: cost_code}, cca: self.cca.title},
      effects: {cca: self.cca.id, budget: self.id},
      data: {},
      )
  end

  def log_updated
    if saved_change_to_purpose?
      old_purpose, new_purpose = saved_change_to_purpose
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Budget's purpose was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {budget: cost_code}, cca: self.cca.title},
        effects: {budget: self.id, cca: self.cca.id},
        data: {purpose: {from: old_purpose, to: new_purpose}},
        )
    end
    if saved_change_to_budget_data_id?
      old_budget_data_id, new_budget_data_id = saved_change_to_budget_data_id
      budget_data = BudgetDatum.where(id: [old_budget_data_id, new_budget_data_id]).index_by(&:id)
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Budget's total amount was changed",
        actor_name: budget_data[new_budget_data_id]&.changer&.username || "System",
        actor_type: budget_data[new_budget_data_id]&.changer&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: budget_data[new_budget_data_id]&.changer_id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {budget: cost_code}, cca: self.cca.title},
        effects: {budget: self.id},
        data: {amount: {from: ActionController::Base.helpers.number_to_currency(budget_data[old_budget_data_id]&.value, unit: "£"),
                        to: ActionController::Base.helpers.number_to_currency(budget_data[new_budget_data_id]&.value, unit: "£")},
               comment: budget_data[new_budget_data_id].comment}.compact_blank,
        )
    end
  end



  # Calculate the total spent amount (ORDER_PLACED purchases only)
  # Delegates to BudgetFigures service
  def spent_amount
    budget_figures.spent_amount
  end

  # Calculate the total committed amount (ORDER_APPROVED purchases only)
  # Delegates to BudgetFigures service
  def committed_amount
    budget_figures.committed_amount
  end

  # Calculate the total pending amount
  # Delegates to BudgetFigures service
  def pending_amount
    budget_figures.pending_amount
  end

  # Calculate the total allocated budget (spent + committed + pending)
  # Delegates to BudgetFigures service
  def total_allocated
    budget_figures.total_allocated
  end

  # Calculate the remaining budget available for new purchases
  # Delegates to BudgetFigures service
  def remaining_budget(excluded_purchase = nil)
    budget_figures.remaining_budget(excluded_purchase: excluded_purchase)
  end

  # Check if a proposed purchase amount would overspend the budget
  # Returns the overage amount if purchase would cause overspend, nil otherwise
  # Delegates to BudgetFigures service
  def would_overspend?(amount, excluded_purchase = nil)
    budget_figures.would_overspend?(amount, excluded_purchase: excluded_purchase)
  end

  # Find other pending requests that would no longer fit in the budget after
  # this purchase transitions to ORDER_APPROVED (committed)
  # Delegates to BudgetFigures service
  def other_pending_requests(current_purchase_amount, excluded_purchase = nil)
    budget_figures.other_pending_requests(current_purchase_amount, excluded_purchase: excluded_purchase)
  end

  private

  # Get or create the BudgetFigures service instance for this budget
  def budget_figures
    @budget_figures ||= BudgetFigures.new(self)
  end
end
