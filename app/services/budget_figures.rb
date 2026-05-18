# frozen_string_literal: true

# Service class for calculating budget figures and allocations
# Handles spent, committed, pending, and remaining budget amounts
# Also provides overspend detection and identifies other pending requests that would be affected by a new purchase.
#
# Only considers purchases with active approval steps:
# - nil (pending review)
# - ReviewerAction::APPROVE
# - ReviewerAction::REQUEST_MORE_INFO
# - ReviewerAction::SEND_TO_PREVIOUS_STAGE
class BudgetFigures
  # Active reviewer actions that indicate a purchase is still being processed
  ACTIVE_ACTIONS = [
    nil, # pending review
    ReviewerAction::APPROVE,
    ReviewerAction::REQUEST_MORE_INFO,
    ReviewerAction::SEND_TO_PREVIOUS_STAGE
  ].freeze

  def initialize(budget)
    @budget = budget
  end

  # Calculate the total spent amount (ORDER_PLACED purchases only)
  # These are purchases that have been ordered and are in the system.
  # Only considers active purchases.
  def spent_amount
    purchase_amount_for_stages([Stage::ORDER_PLACED])
  end

  # Calculate the total committed amount (ORDER_APPROVED purchases only)
  # These are approved purchases waiting to be ordered.
  # Only considers active purchases.
  def committed_amount
    purchase_amount_for_stages([Stage::ORDER_APPROVED])
  end

  # Calculate the total pending amount
  # These are purchases submitted but not yet approved (all intermediate stages).
  # Only considers active purchases.
  def pending_amount
    purchase_amount_for_stages(
      [Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW]
    )
  end

  # Calculate the total allocated budget (spent + committed + pending)
  def total_allocated
    spent_amount + committed_amount + pending_amount
  end

  # Calculate the remaining budget available for new purchases
  # Option to exclude a purchase (eg for the show page of that purchase)
  # remaining_budget = current_value - (spent + committed + pending - excluded_purchase)
  def remaining_budget(excluded_purchase: nil)
    if excluded_purchase
      @budget.current_value - (total_allocated - excluded_purchase.total_cost)
    else
      @budget.current_value - total_allocated
    end
  end

  # Check if a proposed amount would overspend the budget
  # Option to exclude a purchase (eg for the show page of that purchase)
  # Returns the overage amount (positive number) if value would cause overspend, nil otherwise
  def would_overspend?(amount, excluded_purchase: nil)
    if excluded_purchase
      total_allocated = self.total_allocated - excluded_purchase.total_cost
    else
      total_allocated = self.total_allocated
    end
    overage = (total_allocated + amount) - @budget.current_value
    overage.positive? ? overage : nil
  end

  # Find other pending requests that would no longer fit in the budget after
  # this purchase transitions to ORDER_APPROVED (committed).
  # Returns a hash with count and total cost of affected purchases.
  def other_pending_requests(current_purchase_amount, excluded_purchase: nil)
    return { count: 0, total: BigDecimal('0') } if remaining_budget(excluded_purchase: excluded_purchase) > current_purchase_amount

    # Calculate remaining space after this purchase becomes committed
    space_after_commit = remaining_budget(excluded_purchase: excluded_purchase) - current_purchase_amount

    # Find pending purchases that won't fit in the remaining space
    pending_stage_ids = ApprovalStep
                        .where(stage: [Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW])
                        .where(reviewer_action: ACTIVE_ACTIONS)
                        .pluck(:id)
    
    pending_purchases = excluded_purchase ? @budget.purchases.where(approval_step_id: pending_stage_ids).where.not(id: excluded_purchase.id) : @budget.purchases.where(approval_step_id: pending_stage_ids)
    
    affected = []
    pending_purchases.each do |purchase|
      if purchase.total_cost > space_after_commit
        affected << purchase
      end
    end

    {
      count: affected.size,
      total: affected.sum(&:total_cost)
    }
  end

  private

  # Helper method to calculate total purchase amount for given stages
  # Only includes purchases with active approval steps
  def purchase_amount_for_stages(stages)
    total = BigDecimal('0')

    purchases = Purchase
                  .includes(:items)
                  .where(budget_id: @budget.id)
                  .joins(:current_step)
                  .where(approval_steps: { reviewer_action: ACTIVE_ACTIONS })
                  .where(approval_steps: { stage: stages })
                  .all

    purchases.each do |purchase|
      total += purchase.total_cost
    end
    total
  end
end
