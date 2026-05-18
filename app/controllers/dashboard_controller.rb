# frozen_string_literal: true

# Renders the role appropriate landing page after sign in.
#
# `#academic` shows the student or academic lead dashboard with their
# own purchases, the CCA activity feed, training status, and quick
# links.
#
# `#staff` renders the safety, finance, technician, or sysadmin
# dashboard with role specific stat tiles, pending request lists, and
# budget warnings.
#
# `#none` is the fallback for authenticated users who do not have a
# role yet. They only see the global purchases page.
#
# The home route dispatches to one of these three based on the user's
# `user_type`.
class DashboardController < ApplicationController

  include CcaActivityHelper

  # GET /dashboard/academic. Redirects users who are not academics, or
  # academics with no CCA membership, to the appropriate fallback.
  # Otherwise loads the academic dashboard data via
  # `init_academic_dashboard_data`.
  def academic
    unless current_user.user_type == 'academic'
      redirect_to root_path
      return
    end

    unless @user_cca || current_user.academic_accesses.any?
      # this fix might be better?
      redirect_to '/dashboard/none',
                  alert: 'You are not assigned to any CCAs, please contact an admin if this is unexpected.'
      return
    end

    # Landing page after login:
    #     1- purchase requests with status badges,
    #     2- CCA team,
    #     3- training status,
    #     4- tasks needing attention.
    init_academic_dashboard_data
  end

  # GET /dashboard/staff. Loads role specific tiles, pending request
  # queues, budget warnings, and the recent staff activity feed. The
  # tiles a user sees depend on which staff roles they hold.
  def staff
    authorize! :read, :analytics_dashboard

    # Widgets are initialised in approval-workflow order (safety -> finance -> technician),
    # mirroring Stage::VALUES so reviewers see roles in the same sequence as the purchase
    # lifecycle. Sysadmin is workflow-independent and sits last. The view renders
    # sections in the same order. Order has no functional effect (each widget set is
    # independent), only display order for users with multiple roles.
    @safety_widgets     = init_safety_widgets     if safety_staff?
    @finance_widgets    = init_finance_widgets    if finance_staff?
    @technician_widgets = init_technician_widgets if current_user.cca_technician?
    @sysadmin_widgets   = init_sysadmin_widgets   if current_user.system_admin?

    @unread_notification_count = current_unread_notification_count

    @staff_type = get_staff_type
  end

  def global_manager
    respond_to do |format|
      format.html {
        authorize! :read, :global_manager_dashboard
        @widgets = init_global_manager_widgets
      }
      format.xlsx {
        authorize! :export, :global_manager_report
        response.headers[
          'Content-Disposition'
        ] = 'attachment; filename=manager_report.xlsx'
      }
    end
  end

  # GET /dashboard/none. Catch all for users with no assigned role.
  # Renders a minimal page with a global purchases link and a
  # "contact a sysadmin" message.
  def none
    return if current_user.user_type == 'none' || @user_cca.nil? || current_user.academic_accesses.none?

    redirect_to root_path
    nil
  end

  private

  def safety_staff?
    current_user.safety_team? || current_user.safety_coordinator?
  end

  def finance_staff?
    current_user.finance_team? || current_user.finance_coordinator?
  end

  def init_academic_dashboard_data
    @user_purchases = Purchase.where(
      requestor_id: current_user.id
    ).includes(
      :approval_steps
    ).order(
      :created_at
    ).last(
      3
    )

    @cca_activity = get_recent_activity_for_cca(@user_cca.id, 3)
    @user_trainings = current_user.assigned_trainings.active&.first(3)
    @user_tasks = user_tasks
  end

  #   user's tasks:
  #     - purchase requests with reviewer action request_more_info that the user is the requestor of
  #     - any unread notifications
  #     - any uncompleted trainings
  def user_tasks
    purchases_need_info = Purchase
                          .joins(:approval_steps)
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

    uncompleted_trainings = current_user
                            .assigned_trainings
                            .active
                            &.where(
                              completed_at: nil
                            )
                            &.includes(
                              :training_module
                            )

    (purchases_need_info + unread_notifications + uncompleted_trainings)
      .sort_by(&:updated_at)
      .reverse
      .take(3)
  end

  # =================================================================
  # Staff dashboard widgets — one builder per role.
  # Each returns a hash of named lists/counts the view destructures.
  # All queries reuse existing scopes; lists capped at 10.
  # =================================================================

  def init_safety_widgets
    pending_scope = Purchase.joins(:current_step)
                            .merge(ApprovalStep.pending)
                            .where(approval_steps: { stage: Stage::MEE_SAFETY_REVIEW })
                            .where.not(id: Purchase.awaiting_student_response)
    pending_count = pending_scope.count

    {
      pending_count: pending_count,
      pending_recent: pending_scope
                      .includes(:cca, :requestor, :supplier, :current_step)
                      .order('approval_steps.created_at ASC')
                      .limit(10),
      awaiting_response: Purchase.awaiting_student_response
                                 .joins(:current_step)
                                 .where(approval_steps: { stage: Stage::MEE_SAFETY_REVIEW })
                                 .includes(:cca, :requestor, :current_step)
                                 .limit(10),
      my_recent_decisions: ApprovalStep.completed
                                       .where(reviewer_id: current_user.id,
                                              stage: Stage::MEE_SAFETY_REVIEW)
                                       .includes(purchase: %i[cca requestor])
                                       .order(created_at: :desc)
                                       .limit(10),
      stats: build_stat_tiles(
        pending_label: 'Pending Reviews',
        pending_icon:  'clipboard-check-fill',
        pending_count: pending_count,
        pending_scope: pending_scope
      )
    }
  end

  def init_finance_widgets
    pending_scope = Purchase.joins(:current_step)
                            .merge(ApprovalStep.pending)
                            .where(approval_steps: { stage: Stage::MEE_FINANCE_REVIEW })
                            .where.not(id: Purchase.awaiting_student_response)
    pending_count = pending_scope.count

    {
      pending_count: pending_count,
      pending_recent: pending_scope
                      .includes(:cca, :requestor, :supplier, :current_step)
                      .order('approval_steps.created_at ASC')
                      .limit(10),
      budget_warnings: compute_budget_warnings,
      my_recent_decisions: ApprovalStep.completed
                                       .where(reviewer_id: current_user.id,
                                              stage: Stage::MEE_FINANCE_REVIEW)
                                       .includes(purchase: %i[cca requestor])
                                       .order(created_at: :desc)
                                       .limit(10),
      stats: build_stat_tiles(
        pending_label: "Pending Reviews",
        pending_icon:  'clipboard-check-fill',
        pending_count: pending_count,
        pending_scope: pending_scope
      )
    }
  end

  def init_technician_widgets
    awaiting_scope = Purchase.joins(:current_step)
                             .merge(ApprovalStep.pending)
                             .where(approval_steps: { stage: Stage::ORDER_APPROVED })
    awaiting_count = awaiting_scope.count

    {
      awaiting_order_count: awaiting_count,
      awaiting_order: awaiting_scope
                      .includes(:cca, :requestor, :supplier, :current_step)
                      .order('approval_steps.created_at ASC')
                      .limit(10),
      recently_ordered: Purchase.joins(:current_step)
                                .where(approval_steps: { stage: Stage::ORDER_PLACED })
                                .includes(:cca, :requestor, :supplier, :current_step)
                                .order('approval_steps.updated_at DESC')
                                .limit(10),
      unable_to_order: Purchase.joins(:current_step)
                               .where(approval_steps: { stage: Stage::UNABLE_TO_ORDER })
                               .includes(:cca, :requestor, :supplier, :current_step)
                               .order('approval_steps.updated_at DESC')
                               .limit(10),
      stats: build_stat_tiles(
        pending_label: 'Awaiting order',
        pending_icon:  'cart-check-fill',
        pending_count: awaiting_count,
        pending_scope: awaiting_scope
      )
    }
  end

  def init_sysadmin_widgets
    user_count            = User.active.count
    cca_count             = Cca.active.count
    open_purchase_count   = Purchase.joins(:current_step).merge(ApprovalStep.pending).count
    training_module_count = TrainingModule.active.count

    {
      user_count: user_count,
      cca_count: cca_count,
      open_purchase_count: open_purchase_count,
      training_module_count: training_module_count,
      recent_activity: ApprovalStep.completed
                                   .includes(:reviewer, purchase: :cca)
                                   .order(created_at: :desc)
                                   .limit(10),
      stats: [
        { label: 'Active users',     value: user_count,            path: users_path,              icon: 'people' },
        { label: 'Active CCAs',      value: cca_count,             path: manage_ccas_path,        icon: 'diagram-3' },
        { label: 'Open purchases',   value: open_purchase_count,   path: purchases_ccas_path,     icon: 'basket' },
        { label: 'Training modules', value: training_module_count, path: assigned_trainings_path, icon: 'mortarboard' }
      ]
    }
  end

  def init_global_manager_widgets
    active_cca_count    = Cca.active.count
    active_member_count = AcademicAccess.active.distinct.count(:user_id)

    total_budget = BudgetDatum.where(id: Budget.active.select(:budget_data_id)).sum(:value)

    spend_sql = 'items.quantity * items.unit_cost'

    total_spend = Item.joins(purchase: :current_step)
                      .where(approval_steps: { stage: Stage::ORDER_PLACED })
                      .where(items: { discarded_at: nil })
                      .sum(spend_sql)

    by_stage = ApprovalStep.joins(:purchase)
                           .where(id: Purchase.select(:approval_step_id))
                           .group(:stage)
                           .count

    pending_count   = ApprovalStep.pending
                                   .where.not(stage: Stage::ORDER_PLACED)
                                   .joins(:purchase)
                                   .where(id: Purchase.select(:approval_step_id))
                                   .count
    declined_count  = ApprovalStep.joins(:purchase).where(id: Purchase.select(:approval_step_id), reviewer_action: ReviewerAction::DECLINE).count
    withdrawn_count = ApprovalStep.joins(:purchase).where(id: Purchase.select(:approval_step_id), reviewer_action: ReviewerAction::WITHDRAW).count
    ordered_count   = by_stage[Stage::ORDER_PLACED] || 0

    top_ccas_by_spend = Cca.active
                           .joins(purchases: [:current_step, :items])
                           .where(approval_steps: { stage: Stage::ORDER_PLACED })
                           .where(items: { discarded_at: nil })
                           .group('ccas.id', 'ccas.title')
                           .order(Arel.sql("SUM(#{spend_sql}) DESC"))
                           .limit(5)
                           .pluck('ccas.id', 'ccas.title', Arel.sql("SUM(#{spend_sql})"))

    {
      total_budget: total_budget,
      total_spend: total_spend,
      total_remaining: total_budget - total_spend,
      active_cca_count: active_cca_count,
      active_member_count: active_member_count,
      pending_count: pending_count,
      ordered_count: ordered_count,
      declined_count: declined_count,
      withdrawn_count: withdrawn_count,
      top_ccas_by_spend: top_ccas_by_spend,
      stats: [
        { label: 'Total Budget',   value: total_budget,               icon: 'wallet2',         format: :currency },
        { label: 'Total Spend',    value: total_spend,                icon: 'graph-up',        format: :currency },
        { label: 'Remaining',      value: total_budget - total_spend, icon: 'piggy-bank',      format: :currency },
        { label: 'Active CCAs',    value: active_cca_count,           icon: 'diagram-3',       format: :integer  },
        { label: 'Active Members', value: active_member_count,        icon: 'people',          format: :integer  },
        { label: 'Pending',        value: pending_count,              icon: 'hourglass-split', format: :integer  },
        { label: 'Ordered',        value: ordered_count,              icon: 'basket',          format: :integer  },
        { label: 'Declined',       value: declined_count,             icon: 'x-circle',        format: :integer  }
      ]
    }
  end

  # Flags CCAs whose in-progress purchase value is approaching their total allocated budget.
  #
  # Two figures are compared per CCA:
  #   * budget_total - the CCA's total allocated budget (sum of all active budget rows).
  #   * open_total   - the value of purchases currently in progress: submitted but not yet
  #                    placed, declined, or withdrawn (uses ApprovalStep.open_request).
  #                    Computed from items as quantity * unit_cost * VAT factor.
  #
  # Returns the top limit CCAs whose open_total / budget_total is >= `threshold`,
  # sorted by ratio descending.
  #
  # TODO: replace with REQ-29's committed / pending / spent figures once those are
  # computed on Budget directly.
  def compute_budget_warnings(threshold: 0.8, limit: 5)
    budget_totals = Budget.active
                          .joins('INNER JOIN budget_data ON budget_data.id = budgets.budget_data_id')
                          .group(:cca_id)
                          .sum('budget_data.value')

    open_totals = Purchase.joins(:items, :current_step)
                          .merge(ApprovalStep.open_request)
                          .where(items: { discarded_at: nil })
                          .group(:cca_id)
                          .sum(<<-SQL.squish)
                            items.quantity * items.unit_cost *
                            CASE WHEN items.vat_included THEN 1.0 ELSE 1.2 END
                          SQL

    cca_lookup = Cca.active.where(id: budget_totals.keys).index_by(&:id)

    budget_totals.filter_map { |cca_id, budget_total|
      next if budget_total.to_d.zero?
      next unless (cca = cca_lookup[cca_id])

      open_total = open_totals[cca_id] || 0
      ratio = open_total.to_d / budget_total.to_d
      next if ratio < threshold

      { cca: cca, budget_total: budget_total, open_total: open_total, ratio: ratio }
    }.sort_by { |w| -w[:ratio] }.first(limit)
  end

  def build_stat_tiles(pending_label:, pending_icon:, pending_count:, pending_scope:)
    [
      { label: pending_label,        value: pending_count,                  icon: pending_icon },
      { label: 'Avg days waiting',   value: avg_days_waiting(pending_scope), icon: 'clock-fill' },
      { label: 'Reviewed this week', value: reviewed_this_week_count,        icon: 'check-circle-fill' },
      { label: 'Open across system', value: open_across_system_count,        icon: 'graph-up-arrow' }
    ]
  end

  def avg_days_waiting(scope)
    rows = scope.includes(:current_step).to_a
    return 0 if rows.empty?
    total_seconds = rows.sum { |p| Time.current - p.current_step.created_at }
    ((total_seconds / rows.size) / 86_400.0).round(1)
  end

  def reviewed_this_week_count
    ApprovalStep.completed
                .where(reviewer_id: current_user.id, updated_at: 1.week.ago..)
                .count
  end

  def open_across_system_count
    Purchase.joins(:current_step).merge(ApprovalStep.pending).count
  end

  def get_staff_type
    if current_user.staff_accesses.active.count > 1
      'staff'
    elsif safety_staff?
      'safety'
    elsif finance_staff?
      'finance'
    elsif current_user.cca_technician?
      'technician'
    elsif current_user.system_admin?
      'admin'
    else
      'staff'
    end
  end
end
