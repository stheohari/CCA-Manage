# frozen_string_literal: true

class BudgetsController < ApplicationController
  before_action :set_cca
  before_action :set_budget, only: %i[show edit update discard]

  def index
    @budgets = @cca.budgets
  end

  def show; end
  before_action :set_budget, only: [:show, :edit, :update, :destroy]

  def index
    @budgets = @cca.budgets.active
    @total_budget = @cca.total_budget
  end

  def show
    @budget = @cca.budgets.find(params[:id])
  end

  def new
    @budget = Budget.new
  end

  def edit; end

  def create
    @budget = @cca.budgets.new(budget_params)
    @budget.created_by_id = current_user.id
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
    if @cca.budgets.update(budget_params)
      redirect_to cca_budget_path(@cca, @budget), notice: 'Budget was successfully updated.'
    else
      render :edit
    end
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
end
