# frozen_string_literal: true

# Handles budget code management for CCAs.
# Finance staff can create, edit, and remove budget codes per CCA.
# Each budget change creates a BudgetDatum record for audit history.

class BudgetsController < ApplicationController
  before_action :set_cca
  before_action :set_budget, only: %i[show edit update destroy]

  def index
    @budgets = @cca.budgets.active
    @total_budget = @cca.total_budget

    @pie_colours = %w[#440099 #A31621 #DB222A #8B8BAE #526760]

    @budget_data = @budgets.map do |budget|
      latest = budget.budget_data.order(created_at: :desc).first
      [
        budget.cost_code,
        latest&.value || 0
      ]
    end

    @budgets_spending = @budgets.map do |budget|
      all_data = get_data_for_budget budget
      [
        all_data[:CostCode],
        all_data[:Remaining]
      ]
    end
  end

  def show
    @budget = @cca.budgets.find(params[:id])

    @pie_colours = %w[#440099 #A31621 #DB222A #8B8BAE #526760]
    @budget_data = get_data_for_budget @budget

    @purchases = Purchase.where(budget_id: @budget.id).order(updated_at: :desc).first(10)
  end

  def new
    @budget = @cca.budgets.new
  end

  def edit; end

  def create
    @budget = @cca.budgets.new(budget_params.except(:initial_amount))
    if budget_params[:initial_amount] == "" || budget_params[:initial_amount].to_i <= 0.0
      redirect_to new_cca_budget_path, alert: "Please enter a valid value amount."
      return
    end
    if @budget.save
      BudgetDatum.create(
        budget_id: @budget.id,
        value: budget_params[:initial_amount],
        changer_id: current_user.id,
        comment: 'Initial budget allocation'
      )
      redirect_to cca_budgets_path(@cca), notice: 'Budget was successfully created.'
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @budget = @cca.budgets.find(params[:id])
    if @budget.update(budget_params.except(:initial_amount))
      latest = @budget.budget_data.order(created_at: :desc).first
      latest.update!(
        value: budget_params[:initial_amount].to_i,
        changer_id: current_user.id,
        comment: 'Budget updated'
      )
      redirect_to cca_budget_path(@cca, @budget), notice: 'Budget was successfully updated.'
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @budget = @cca.budgets.find(params[:id])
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


  # for each budget, have:
  #   - amount spent
  #   - amount pending approval
  #   - remaining amount (if negative, don't display on chart?)
  def get_data_for_budget(budget)
    completed_purchases = Purchase.where(cca_id: @cca.id, budget_id: budget.id).completed.all
    pending_stages = Stage::MEE_FINANCE_REVIEW, Stage::MEE_SAFETY_REVIEW, Stage::ORDER_APPROVED, Stage::REQUESTED
    active_actions = ReviewerAction::APPROVE, ReviewerAction::REQUEST_MORE_INFO, ReviewerAction::SEND_TO_PREVIOUS_STAGE, nil
    budget_total = budget.budget_data.order(created_at: :desc).first&.value
    pending_purchases = Purchase
                          .where(cca_id: @cca.id, budget_id: budget.id)
                          .joins(:current_step)
                          .where(approval_steps: { reviewer_action: active_actions })
                          .where(approval_steps: { stage: pending_stages })
                          .all
    {
      "CostCode": budget.cost_code,
      "Total": budget_total,
      "Spent": completed_purchases.map(&:total_cost).sum,
      "Pending": pending_purchases.map(&:total_cost).sum,
      "Remaining": budget_total ? budget_total - completed_purchases.map(&:total_cost).sum - pending_purchases.map(&:total_cost).sum : 0
    }
  end
end
