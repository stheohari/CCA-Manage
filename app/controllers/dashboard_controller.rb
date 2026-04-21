# frozen_string_literal: true

class DashboardController < ApplicationController

  include CcaActivityHelper

  def academic
    unless current_user.user_type == 'academic'
      redirect_to root_path
      return
    end

    unless @user_cca
      # added this so that users with no cca can log in and still view the minimal info
      # i understand this probably isn't a fantastic fix, so feel free to change it
      @user_purchases = []
      @cca_activity = []
      @user_training = []
      @user_tasks = []
      flash.now[:alert] = 'You are not assigned to any CCAs, please contact an admin if this is unexpected.'
      return
    end

    # Landing page after login:
    #     1- purchase requests with status badges,
    #     2- CCA team,
    #     3- training status,
    #     4- tasks needing attention.
    init_academic_dashboard_data
  end

  def staff
    return if current_user.user_type == 'staff'

    redirect_to root_path
    nil
  end

  def none
    if current_user.user_type == 'none'
      redirect_to items_path
      return
    else
      redirect_to root_path
      return
    end
  end

  private

  def init_academic_dashboard_data
    @user_purchases = Purchase.where(requestor_id: current_user.id).includes(:approval_steps).order(:created_at).last(10)
    @cca_activity = get_recent_activity_for_cca(@user_cca.id)
    @user_training = current_user.assigned_trainings.active
    @user_tasks = user_tasks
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

    unread_notifications = UserNotification
                           .where(
                             receiver_id: current_user.id,
                             discarded_at: nil
                           )
                           .includes(:notification)

    uncompleted_trainings = @user_training.where(completed_at: nil).includes(:training_module)

    (purchases_need_info + unread_notifications + uncompleted_trainings)
      .sort_by(&:updated_at)
      .reverse
      .take(10)
  end
end
