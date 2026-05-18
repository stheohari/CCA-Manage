# frozen_string_literal: true

# Handles budget code management for CCAs.
# Finance staff can create, edit, and remove budget codes per CCA.
# Every value change goes through Budget.create_budget or
# Budget#update_budget so budget_data_id stays in sync with the
# reader (Budget#current_value) and BudgetDatum history is preserved.

class BudgetsController < ApplicationController
  before_action :set_cca
  before_action :authorize_cca_access
  before_action :authorize_read,  only: %i[index show]
  before_action :authorize_write, only: %i[new create edit update destroy]
  before_action :set_budget,      only: %i[show edit update destroy]

  def index
    @budgets = @cca.budgets.active
    @total_budget = @cca.total_budget

    @pie_colours = %w[#440099 #A31621 #DB222A #8B8BAE #526760]

    @budget_data = @budgets.map do |budget|
      [
        budget.cost_code,
        budget.current_value
      ]
    end

    @budgets_spending = @budgets.map do |budget|
      all_data = get_data_for_budget budget
      [
        budget.cost_code,
        all_data[3][:data].values[0]
      ]
    end
  end

  def show
    @budget = @cca.budgets.find(params[:id])

    @pie_colours = %w[#440099 #DB222A #8B8BAE #A31621 #526760]
    @budget_data = get_data_for_budget @budget

    @purchases = Purchase
                   .includes(:supplier, :cca, :requestor, :current_step, :items)
                   .where(budget_id: @budget.id)
                   .order(updated_at: :desc)
                   .first(10)
  end

  def new
    @budget = @cca.budgets.new
  end

  def edit; end

  def create
    parsed_amount, amount_error = parse_amount(budget_params[:initial_amount])
    return render_new_with_amount_error(amount_error) if parsed_amount.nil?

    @budget = build_budget_via_model(parsed_amount)
    redirect_to cca_budgets_path(@cca), notice: 'Budget was successfully created.'
  rescue ActiveRecord::RecordInvalid => e
    @budget = e.record.is_a?(Budget) ? e.record : new_form_budget
    render :new, status: :unprocessable_content
  end

  def update
    parsed_amount, amount_error = parse_amount(budget_params[:initial_amount])
    if parsed_amount.nil?
      @budget.errors.add(:initial_amount, amount_error)
      return render :edit, status: :unprocessable_content
    end

    Budget.transaction do
      @budget.update!(budget_params.except(:initial_amount))
      @budget.update_budget(parsed_amount, current_user.id, 'Budget updated')
    end
    redirect_to cca_budget_path(@cca, @budget), notice: 'Budget was successfully updated.'
  rescue ActiveRecord::RecordInvalid
    render :edit, status: :unprocessable_content
  end

  def destroy
    @budget.destroy
    redirect_to cca_budgets_path(@cca), notice: 'Budget was successfully discarded.'
  end

  private

  def set_cca
    @cca = Cca.find(params[:cca_id])
  end

  def set_budget
    @budget = @cca.budgets.find(params[:id])
  end

  def budget_params
    params.expect(budget: %i[cost_code budget_type purpose initial_amount])
  end

  # a user can only see this CCA's budgets if they can see the CCA.
  def authorize_cca_access
    authorize! :read, @cca
  end

  def authorize_read
    authorize! :read, Budget
  end

  def authorize_write
    authorize! :manage, Budget
  end

  # Parse the form's initial_amount as a non-negative BigDecimal.
  # Returns [parsed_amount, nil] on success, [nil, error_message] on failure.
  # Rejects blank, non-numeric, and negative values with a user-facing message.
  def parse_amount(raw)
    stripped = raw.to_s.strip
    return [nil, 'must be provided'] if stripped.blank?

    parsed = BigDecimal(stripped)
    return [nil, 'must be greater than or equal to zero'] if parsed.negative?

    [parsed, nil]
  rescue ArgumentError
    [nil, 'must be a number']
  end

  def render_new_with_amount_error(message)
    @budget = new_form_budget
    @budget.errors.add(:initial_amount, message)
    render :new, status: :unprocessable_content
  end

  def new_form_budget
    @cca.budgets.new(budget_params.except(:initial_amount))
  end

  def build_budget_via_model(parsed_amount)
    Budget.create_budget(
      budget_params[:cost_code],
      budget_params[:budget_type],
      @cca.id,
      parsed_amount,
      current_user.id,
      budget_params[:purpose]
    )
  end


  # for each budget, have:
  #   - amount spent
  #   - amount pending approval
  #   - remaining amount (if negative, don't display on chart?)
  def get_data_for_budget(budget)
    completed_purchases = Purchase.includes(:items).where(cca_id: @cca.id, budget_id: budget.id).completed.all
    pending_stages = Stage::MEE_FINANCE_REVIEW, Stage::MEE_SAFETY_REVIEW, Stage::ORDER_APPROVED, Stage::REQUESTED
    active_actions = ReviewerAction::APPROVE, ReviewerAction::REQUEST_MORE_INFO, ReviewerAction::SEND_TO_PREVIOUS_STAGE, nil
    budget_total = budget.current_value
    pending_purchases = Purchase
                          .includes(:items)
                          .where(cca_id: @cca.id, budget_id: budget.id)
                          .joins(:current_step)
                          .where(approval_steps: { reviewer_action: active_actions })
                          .where(approval_steps: { stage: pending_stages })
                          .all
    [
      {
        name: "Total",
        data: { 'Total vs. Spent/Pending' => budget_total },
        stack: '1'
      },
      {
        name: "Spent",
        data: { 'Total vs. Spent/Pending' => completed_purchases.map(&:total_cost).sum },
        stack: '2'
      },
      {
        name: "Pending",
        data: { 'Total vs. Spent/Pending' => pending_purchases.map(&:total_cost).sum },
        stack: '2'
      },
      {
        name: 'Net Remaining',
        data: { 'Total vs. Spent/Pending' => budget_total ? budget_total - completed_purchases.map(&:total_cost).sum - pending_purchases.map(&:total_cost).sum : 0 },
        stack: '3'
      }
    ]
  end
end
