# frozen_string_literal: true

class DashboardController < ApplicationController
  def academic
    redirect_to root_path unless current_user.user_type == 'academic'
    # Landing page after login:
    #     1- purchase requests with status badges,
    #     2- CCA team,
    #     3- training status,
    #     4- tasks needing attention.
    init_academic_dashboard_data
  end

  def staff
    redirect_to root_path unless current_user.user_type == 'staff'
  end

  private

  def init_academic_dashboard_data
    @user_purchases = Purchase.where(requestor_id: current_user.id).order(:created_at).last(10)
    @cca_activity = get_recent_activity_for_cca(@user_cca.id)
    @user_training = current_user.assigned_trainings
    @user_tasks = user_tasks
  end

  def get_recent_activity_for_cca(cca_id)
    # get purchase logs for this CCA's purchases
    purchase_logs = PurchaseLog.joins(purchase: :cca)
                               .where(ccas: { id: cca_id })
                               .includes(:creator, purchase: %i[requestor supplier cca])

    # get approval steps for this CCA's purchases
    approval_steps = ApprovalStep.joins(purchase: :cca)
                                 .where(ccas: { id: cca_id })
                                 .includes(:reviewer, purchase: %i[requestor supplier cca])

    # get budget data for this CCA's budgets if user can read budget data
    if can?(:read, Budget, id: @user_cca.budgets.ids)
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
      .take(10)
  end

  #   user's tasks:
  #     - purchase requests with reviewer action request_more_info that the user is the requestor of
  #     - any unread notifications
  #     - any uncompleted trainings
  def user_tasks
    purchases_need_info = Purchase.joins(:approval_steps)
                                  .where(
                                    approval_steps: {
                                      reviewer_action: ReviewerAction::REQUEST_MORE_INFO
                                    },
                                    requestor_id: current_user.id
                                  )
                                  .distinct

    unread_notifications = UserNotification.where(receiver_id: current_user.id, discarded_at: nil)

    uncompleted_trainings = @user_training.where(completed_at: nil)

    (purchases_need_info + unread_notifications + uncompleted_trainings)
      .sort_by(&:updated_at)
      .reverse
      .take(10)
  end
end
