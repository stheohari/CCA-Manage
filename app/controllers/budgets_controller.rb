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
  end

  def show
    @budget = @cca.budgets.find(params[:id])
  end

  def new
    @budget = @cca.budgets.new
  end

  def edit; end

  def create
    @budget = @cca.budgets.new(budget_params.except(:initial_amount))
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
end
