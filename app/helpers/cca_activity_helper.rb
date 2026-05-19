# frozen_string_literal: true

# Helpers that gather "recent activity" feeds shown on the CCA overview
# page and the staff dashboard. Pulls from `PurchaseLog`, `ApprovalStep`,
# `BudgetDatum`, and `ItemLog`.
module CcaActivityHelper
  # How far back the activity feeds look. 30 days keeps the feed fresh
  # without ballooning the row count on long-running CCAs.
  ACTIVITY_WINDOW = 30.days

  # Returns the most recent `num_rows` activity events for a specific
  # CCA, combining purchase logs, approval step transitions, budget
  # changes, and item logs. Sorted newest first. Records older than
  # {ACTIVITY_WINDOW} are skipped. Budget data is filtered through
  # CanCanCan so users without budget access do not see budget rows.
  #
  # @param cca_id [Integer] the CCA whose activity to load
  # @param num_rows [Integer] how many events to return (default 10)
  # @return [Array] activity records, newest first
  def get_recent_activity_for_cca(cca_id, num_rows = 10)
    window = num_rows * 4
    since = ACTIVITY_WINDOW.ago

    purchase_logs = PurchaseLog.joins(purchase: :cca)
                               .where(ccas: { id: cca_id })
                               .where('purchase_logs.created_at >= ?', since)
                               .includes(:creator, purchase: %i[requestor supplier cca])
                               .order(created_at: :desc).limit(window)

    approval_steps = ApprovalStep.joins(purchase: :cca)
                                 .where(ccas: { id: cca_id })
                                 .where('approval_steps.created_at >= ?', since)
                                 .includes(:reviewer, purchase: %i[requestor supplier cca])
                                 .order(created_at: :desc).limit(window)

    budget_data = BudgetDatum.joins(budget: :cca)
                             .where(ccas: { id: cca_id })
                             .where('budget_data.created_at >= ?', since)
                             .accessible_by(current_ability)
                             .includes(:changer, budget: [:cca])
                             .order(created_at: :desc).limit(window)

    item_logs = ItemLog.joins(item: { purchase: :cca })
                       .where(ccas: { id: cca_id })
                       .where('item_logs.created_at >= ?', since)
                       .includes(:creator, item: [{ purchase: %i[cca supplier] }])
                       .order(created_at: :desc).limit(window)

    (purchase_logs.to_a + approval_steps.to_a + budget_data.to_a + item_logs.to_a)
      .sort_by(&:created_at)
      .reverse
      .take(num_rows)
  end

  # Returns the most recent `num_rows` activity events across ALL CCAs
  # for the staff dashboard. Only includes completed approval step
  # reviewer actions (i.e. excludes pending steps), so the feed shows
  # actions taken rather than rows merely created.
  #
  # @param num_rows [Integer] how many events to return (default 10)
  # @return [Array] activity records, newest first
  def get_recent_staff_activity(num_rows = 10)
    window = num_rows * 3
    since = ACTIVITY_WINDOW.ago

    purchase_logs = PurchaseLog
                    .where('purchase_logs.created_at >= ?', since)
                    .includes(:creator, purchase: %i[requestor supplier cca])
                    .order(created_at: :desc).limit(window)

    approval_steps = ApprovalStep.reviewer_present.completed
                                 .where('approval_steps.created_at >= ?', since)
                                 .includes(:reviewer, purchase: %i[requestor supplier cca])
                                 .order(created_at: :desc).limit(window)

    item_logs = ItemLog
                .where('item_logs.created_at >= ?', since)
                .includes(:creator, item: [{ purchase: %i[cca supplier] }])
                .order(created_at: :desc).limit(window)

    budget_data = BudgetDatum.accessible_by(current_ability)
                             .where('budget_data.created_at >= ?', since)
                             .includes(:changer, budget: [:cca])
                             .order(created_at: :desc).limit(window)

    (purchase_logs.to_a + approval_steps.to_a + item_logs.to_a + budget_data.to_a)
      .sort_by(&:created_at).reverse.take(num_rows)
  end
end
