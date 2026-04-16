# frozen_string_literal: true

module CcaActivityHelper
  def get_recent_activity_for_cca(cca_id, num_rows = 10)
    # get purchase logs for this CCA's purchases
    purchase_logs = PurchaseLog.joins(purchase: :cca)
                               .where(ccas: { id: cca_id })
                               .includes(:creator, purchase: %i[requestor supplier cca])

    # get approval steps for this CCA's purchases
    approval_steps = ApprovalStep.joins(purchase: :cca)
                                 .where(ccas: { id: cca_id })
                                 .includes(:reviewer, purchase: %i[requestor supplier cca])

    # get budget data for this CCA's budgets if user can read budget data
    budget_data = []
    if can?(:read, Budget)
      budget_data = BudgetDatum.joins(budget: :cca)
                               .where(ccas: { id: cca_id })
                               .includes(:changer, budget: [:cca])
    end

    # get item logs for items in this CCA's purchases
    item_logs = ItemLog.joins(item: { purchase: :cca })
                       .where(ccas: { id: cca_id })
                       .includes(:creator, item: [{ purchase: %i[cca supplier] }])

    # combine all recent activities, sort by created_at in descending order, and limit to 10
    (purchase_logs + approval_steps + (budget_data.presence || []) + item_logs)
      .sort_by(&:created_at)
      .reverse
      .take(num_rows)
  end
end
