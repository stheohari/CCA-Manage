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
    unless current_user.user_type == UserType::STAFF
      redirect_to root_path
      return
    end

    init_staff_dashboard_data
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

  def init_staff_dashboard_data
    case
    when current_user.safety_team? || current_user.safety_coordinator?
      @role_label    = 'Safety Team'
      @pending_label = 'Pending your safety review'
      @pending_kind  = :approve
    when current_user.finance_team? || current_user.finance_coordinator?
      @role_label    = 'Finance Team'
      @pending_label = 'Pending your finance review'
      @pending_kind  = :approve
    when current_user.cca_technician?
      @role_label    = 'CCA Technician'
      @pending_label = 'Approved purchases awaiting order'
      @pending_kind  = :mark_ordered
    else
      @role_label    = 'Staff'
      @pending_label = nil
      @pending_kind  = nil
    end

    if @pending_kind
      base = Purchase.accessible_by(current_ability, @pending_kind)
                     .joins(:current_step)
                     .merge(ApprovalStep.pending)
      base = base.where.not(id: Purchase.awaiting_student_response) if @pending_kind == :approve

      @pending_purchases = base.order('approval_steps.created_at asc').limit(5)
      @stat_pending_count = base.count
      @stat_avg_days = average_days_waiting(base)
    else
      @pending_purchases  = []
      @stat_pending_count = 0
      @stat_avg_days      = 0
    end

    @stat_reviewed_this_week = ApprovalStep.completed
                                           .where(reviewer_id: current_user.id, updated_at: 1.week.ago..)
                                           .count
    @stat_open_total = Purchase.joins(:current_step).merge(ApprovalStep.pending).count

    @recent_activity = get_recent_staff_activity(10)
  end

  def average_days_waiting(scope)
    rows = scope.includes(:current_step).to_a
    return 0 if rows.empty?

    total_seconds = rows.sum { |p| Time.current - p.current_step.created_at }
    ((total_seconds / rows.size) / 86_400.0).round(1)
  end
end
