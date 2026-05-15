# frozen_string_literal: true

# Builds the recent-activity feed used on the academic and staff
# dashboards.
#
# Pulls from four sources (purchase logs, approval steps, budget
# changes, item logs), filters so the last 30 days via the
# ACTIVITY_WINDOW constant, caps the per-source row count, then
# merges and sorts in Ruby to produce a unified timeline.
#
# `get_recent_activity_for_cca` is scoped to one CCA, used on the
# academic dashboard. `get_recent_staff_activity` spread across
# every CCA, used on the staff dashboard.
module CcaActivityHelper
  ACTIVITY_WINDOW = 30.days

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
