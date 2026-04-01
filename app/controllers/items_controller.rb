# frozen_string_literal: true

class ItemsController < ApplicationController
  include Pagy::Method

  # GET items/ (global purchases page)
  def index
    # atm the seeded data has no purchases with the status 'order_placed', so 
    # i'm keeping the old code for now, and will uncomment this later
    # @q = Item.active
    #          .joins(purchase: :approval_steps)
    #          .where(approval_steps: { stage: Stage::ORDER_PLACED })
    #          .includes(:item_categories, purchase: [:supplier, :cca])
    #          .ransack(params[:q])
    @q = Item.active.includes(:item_categories, 
                              purchase: :supplier, 
                              purchase: :cca).ransack(params[:q])

    # sorts and pagination
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
    @q.sorts = 'updated_at desc' if @q.sorts.empty?

    @items = @q.result
    @pagy, @items = pagy(@items, limit: result_limit)

    set_searches
    set_filters
    set_sorts
  end

  private

  def set_searches
    # search contains item.product_code or item.purchase.supplier.supplier_name
    @searches = [:product_code_or_purchase_supplier_supplier_name_cont]
    @search_placeholder = 'Search suppliers/products...'
  end

  def set_filters
    # filter: label, type of dropdown, attribute being filtered, what are the filter options
    @filters = [
      {
        label: 'Category',
        type: :select,
        attribute: :item_categories_category_in,
        collection: ItemCategory.active.distinct.order(:category).pluck(:category)
      },
      {
        label: 'Unit Cost',
        type: :range,
        attribute: :unit_cost
      },
      {
        label: 'Trusted Supplier',
        type: :boolean,
        attribute: :purchase_supplier_trusted_eq,
        collection: [['Trusted', 'true'], ['Not Trusted', 'false']]
      },
      {
        label: 'Purchased By',
        type: :select,
        attribute: :purchase_cca_title_in,
        collection: Cca.active.distinct.order(:title).pluck(:title)
      }
    ]
  end

  def set_sorts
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
