# frozen_string_literal: true

# Handles CCA team information pages.
# Show action displays CCA description, members with roles, and risk assessment link.

class CcasController < ApplicationController
  before_action :authenticate_user!
  before_action :set_cca, only: [:show]
  before_action :authorise_cca_access, only: [:show]

  include CcaActivityHelper

  def show
    # Allow STAFF users to select a specific CCA via cca_id parameter
    if current_user.user_type == UserType::STAFF && params.key?(:cca_id) && params[:cca_id].present?
      selected_cca = Cca.active.find(params[:cca_id])
      authorise_cca_access_for_cca(selected_cca)
      @cca = selected_cca
      @user_cca = selected_cca
    else
      @cca = @user_cca  # Maintain compatibility with view
    end

    @all_ccas = Cca.active.all if current_user.user_type == UserType::STAFF

    @budgets = Budget.active.where(cca_id: @cca.id)
    @members = AcademicAccess.where(cca_id: @cca.id).includes(:user).map(&:user)

    # get recent activity for this cca, including purchase updates, budget updates, cca changes
    @recent_activity = get_recent_activity_for_cca(@cca.id, 20)

    respond_to do |format|
      format.html
      format.xlsx {

        @cca.users
            .joins(academic_accesses: :team_role)
            .merge(AcademicAccess.active)
            .order('team_roles.id')

        Item.active
            .joins(purchase: :approval_steps)
            .where(approval_steps: { stage: Stage::ORDER_PLACED })
            .includes(:item_categories, purchase: [:supplier, :cca])
            .ransack(params[:q])

        @items = Item.active
                     .where(purchase.cca: @cca)

        response.headers[
          'Content-Disposition'
        ] = 'attachment; filename=cca.xlsx'
      }
    end
  end

  def purchases
    # Allow STAFF users to select a specific CCA or view all CCAs via cca_id parameter
    @viewing_all_ccas = false
    if current_user.user_type == UserType::STAFF
      @all_ccas = Cca.active.all
      if params[:cca_id].blank?
        # "All CCAs" option - empty string value
        @viewing_all_ccas = true
      else
        selected_cca = Cca.active.find(params[:cca_id])
        authorise_cca_access_for_cca(selected_cca)
        @user_cca = selected_cca
      end
    end

    if (current_user.user_type == UserType::ACADEMIC && @user_cca.blank?) || current_user.user_type == UserType::NONE
      redirect_to(
        root_path,
        alert: "You are not currently assigned to any CCAs.
                Contact a system admin if this is unexpected."
      )
      return
    end

    # Determine which CCAs to fetch purchases for
    if @viewing_all_ccas
      cca_purchase_ids = Purchase.joins(:cca).where(ccas: { discarded_at: nil }).pluck(:id)
    else
      cca_purchase_ids = @user_cca.purchases.pluck(:id)
    end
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

    # Budget codes visible only to finance-trained users or finance staff
    @show_budget_codes = current_user.finance_trained? || current_user.finance_team? || current_user.finance_coordinator?
  end

  private

  def set_cca
    @cca = Cca.find(params[:id])
  end

  def authorise_cca_access
    # Check if user can access this CCA
    unless can?(:read, @cca)
      redirect_to root_path, status: :forbidden
      return
    end
  end

  def authorise_cca_access_for_cca(cca)
    # Check if user can access the given CCA
    unless can?(:read, cca)
      redirect_to root_path, status: :forbidden
      return
    end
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
