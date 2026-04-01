# frozen_string_literal: true

class PurchasesController < ApplicationController
  def index
    @purchases = Purchase.all
  end

  def show

    id = params[:id]
    @purchase = Purchase.find_by(id: id) or not_found
    @budget_data = BudgetDatum.find(@purchase.budget.budget_data_id)
    @steps = ApprovalStep.where(purchase_id: id)
    @current_step = nil
    if @steps.length.positive?
      @current_step = @steps[-1]
      @steps = @steps[...-1]
    end
    @items = @purchase.items::active
    @item_logs = @purchase.item_logs
    @purchase_logs = @purchase.purchase_logs
    @timeline_data = (@item_logs + @purchase_logs + @steps).sort_by(&:updated_at)
    @stages = Stage.values
    @item_total_cost = @items.reduce(0) { |sum, item| sum + item.total_cost }
    @total_number_items = @items.reduce(0) {|sum, item| sum + item.quantity}

  end
  def new
    @purchase = Purchase.new
  end


end