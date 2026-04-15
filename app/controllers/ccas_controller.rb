# frozen_string_literal: true

class CcasController < ApplicationController
  before_action :authenticate_user!

  def show
    @budgets = Budget.active.where(cca_id: @user_cca.id)
    @members = AcademicAccess.where(cca_id: @user_cca.id).includes(:user).map(&:user)

    # get recent activity for this cca, including purchase updates, budget updates, cca changes
    @recent_activity = get_recent_activity_for_cca(@user_cca.id)
  end

  def purchases
    if @user_cca.blank?
      redirect_to(
        '/',
        alert: "You are not currently assigned to any CCAs.
                Contact a system admin if this is unexpected."
      )
      return
    end

    cca_purchase_ids = @user_cca.purchases.pluck(:id)
    completed_step_ids = ApprovalStep.where(
      stage: Stage::COMPLETED_STAGES,
      reviewer_action: ReviewerAction::APPROVE
    ).or(
      ApprovalStep.where(
        stage: Stage::COMPLETED_STAGES,
        reviewer_action: nil
      )
    ).pluck(:id)

    # keep params shape working with existing filter partial:
    # unit_cost_gteq / unit_cost_lteq interpreted as purchase total cost bounds.
    q_params = params[:q].is_a?(ActionController::Parameters) ? params[:q] : ActionController::Parameters.new

    min_total = parse_decimal(q_params[:unit_cost_gteq])
    max_total = parse_decimal(q_params[:unit_cost_lteq])

    purchase_scope = Purchase.where(
      id: cca_purchase_ids,
      approval_step_id: completed_step_ids
    )

    if min_total || max_total
      totals_scope = purchase_scope.joins(:items).group('purchases.id')
      totals_scope = totals_scope.having('SUM(items.unit_cost * items.quantity) >= ?', min_total) if min_total
      totals_scope = totals_scope.having('SUM(items.unit_cost * items.quantity) <= ?', max_total) if max_total
      purchase_scope = purchase_scope.where(id: totals_scope.select(:id))
    end

    # remove custom keys so ransack doesn't use item unit_cost filter for total cost filter.
    ransack_params = q_params.except(:unit_cost_gteq, :unit_cost_lteq)

    item_scope = Item.joins(:purchase).left_outer_joins(purchase: %i[requestor supplier]).where(
      purchases: { id: purchase_scope.select(:id) }
    ).includes(
      :item_categories,
      purchase: [:supplier, :approval_steps, { items: :item_categories }]
    )

    @q = item_scope.ransack(ransack_params)
    @q.sorts = 'updated_at desc' if @q.sorts.empty?

    @items = @q.result(distinct: true).select(
      'items.*',
      'purchases.updated_at AS purchase_updated_at_sort',
      'purchases.brief_description AS purchase_brief_description_sort',
      'users.surname AS purchase_requestor_surname_sort',
      'suppliers.supplier_name AS purchase_supplier_supplier_name_sort'
    )
    @pagy, @items = pagy(@items)
    @purchases = @items.map(&:purchase).uniq

    @searches = [
      :purchase_requestor_first_name_or_purchase_requestor_surname_or_purchase_brief_description_or_purchase_supplier_supplier_name_cont
    ]
    @search_placeholder = 'Search requestor/description/suppliers...'

    @filters = [
      {
        label: 'Category',
        type: :select,
        attribute: :item_categories_category_in,
        collection: ItemCategory.active.distinct.order(:category).pluck(:category)
      },
      {
        label: 'Total Cost',
        type: :range,
        # reuse unit_cost keys so no other filters need changing in filter file.
        attribute: :unit_cost
      },
      {
        label: 'Trusted Supplier',
        type: :boolean,
        attribute: :purchase_supplier_trusted_eq,
        collection: [%w[Trusted true], ['Not Trusted', 'false']]
      },
      {
        label: 'Approval Status',
        type: :boolean,
        attribute: :purchase_current_step_stage_eq,
        collection: Stage::COMPLETED_STAGES.map { |stage| [Stage.humanise(stage), stage] }
      }
    ]

    @sorts = [
      ['Newest', 'purchase_updated_at desc'],
      ['Oldest', 'purchase_updated_at asc'],
      ['Purchase Desc. (A-Z)', 'purchase_brief_description asc'],
      ['Purchase Desc. (Z-A)', 'purchase_brief_description desc'],
      ['Requestor Surname (A-Z)', 'purchase_requestor_surname asc'],
      ['Requestor Surname (Z-A)', 'purchase_requestor_surname desc'],
      ['Cost (Low to High)', 'unit_cost asc'],
      ['Cost (High to Low)', 'unit_cost desc'],
      ['Supplier (A-Z)', 'purchase_supplier_supplier_name asc'],
      ['Supplier (Z-A)', 'purchase_supplier_supplier_name desc']
    ]
  end

  private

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

    # combine all recent activities, sort by created_at in descending order, and limit to 20
    (purchase_logs + approval_steps + (budget_data.presence || []) + item_logs)
      .sort_by(&:created_at)
      .reverse
      .take(20)
  end

  def parse_decimal(value)
    return nil if value.blank?

    BigDecimal(value.to_s)
  rescue ArgumentError
    nil
  end

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end
end
