class ItemsController < ApplicationController

  # GET items/ (global purchases page)
  def index
    @q = Item.includes(:item_categories, purchase: :supplier).ransack(params[:q])
    @q.sorts = 'updated_at desc' if @q.sorts.empty?

    @items = @q.result
    @pagy, @items = pagy(@items)

    # search contains item.product_code or item.purchase.supplier.supplier_name
    @searches = [:product_code_or_purchase_supplier_supplier_name_cont]

    
    @filters = ['Product Category', 'Trusted Supplier', 'Purchased By']

    # sort options - purchase date, price, product code, supplier name
    @sorts = [
      ['Newest', 'updated_at desc'],
      ['Oldest', 'updated_at asc'],
      ['Product Code (A-Z)', 'product_code asc'],
      ['Product Code (Z-A)', 'product_code desc'],
      ['Cost (Low to High)', 'unit_cost asc'],
      ['Cost (High to Low)', 'unit_cost desc'],
      ['Supplier (A-Z)', 'purchase_supplier_supplier_name asc'],
      ['Supplier (Z-A)', 'purchase_supplier_supplier_name desc']
    ]
  end

end