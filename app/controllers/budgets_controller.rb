# frozen_string_literal: true

# Handles budget code management for CCAs.
# Finance staff can create, edit, and remove budget codes per CCA.
# Each budget change creates a BudgetDatum record for audit history.

class BudgetsController < ApplicationController
  before_action :set_cca
  before_action :set_budget, only: %i[show edit update discard]

  def index
    @budgets = @cca.budgets
  end

  def show; end

  def new
    @budget = Budget.new
  end

  def edit; end

  def create
    @budget = @cca.budgets.new(budget_params)
    if @budget.save
      BudgetData.create(
        budget_id: @budget.id,
        budget: budget_params[:initial_amount],
        changer_id: current_user.id,
        comment: 'Initial budget allocation'
      )
      redirect_to cca_budgets_path(@cca), notice: 'Budget was successfully created.'
    else
      render :new
    end
  end

  def update
    if @budget.update(budget_params)
      redirect_to cca_budget_path(@cca, @budget), notice: 'Budget was successfully updated.'
    else
      render :edit
    end
  end

  def discard
    @budget.discard
    redirect_to cca_budgets_path(@cca), notice: 'Budget was successfully deleted.'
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
