class ItemsController < ApplicationController

  # GET items/ (global purchases page)
  def index
    @q = Item.includes(purchase: :supplier).ransack(params[:q])
    @items = @q.result
    @pagy, @items = pagy(@items)

    @searches = [:product_code_or_purchase_supplier_supplier_name_cont]
    @filters = ['Product Category', 'Trusted Vendor', 'Purchased By']
    @sorts = ['Date Purchased (ASC)']
  end

end