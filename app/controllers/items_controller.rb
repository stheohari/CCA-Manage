# frozen_string_literal: true

# Handles the Global CCA Purchases page.
# Shows items from purchases that have reached the ORDER_PLACED stage.
# Supports search (by product code, description, supplier name),
# filtering (by category, unit cost range, trusted supplier status),
# sorting, and pagination via Ransack and Pagy.

class ItemsController < ApplicationController
  include Pagy::Method

  # GET items/ (global purchases page)
  def index
    @all_items = Item.active
                     .joins(purchase: :approval_steps)
                     .where(approval_steps: { stage: Stage::ORDER_PLACED })
                     .includes(:active_item_categories, purchase: [:supplier, :cca])
    set_searches
    @q = @all_items.ransack(global_search_params)

    # sorts and pagination
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
    @q.sorts = 'updated_at desc' if @q.sorts.empty?
    @pagy, @items = pagy(@q.result, limit: result_limit)

    set_filters
    set_sorts

    respond_to do |format|
      format.html
      format.xlsx {
        authorize! :export, Item
        response.headers[
          'Content-Disposition'
        ] = 'attachment; filename=global-purchases.xlsx'
      }
    end
  end

  private

  def set_searches
    # search contains item.product_code, item.description, or item.purchase.supplier.supplier_name
    @searches = [:product_code_or_description_or_purchase_supplier_supplier_name_cont]
    @search_placeholder = 'Search desc/code/supplier...'
  end

  def set_filters
    # filter: label, type of dropdown, attribute being filtered, what are the filter options
    @filters = [
      {
        label: 'Categories',
        type: :select,
        attribute: :active_item_categories_category_in,
        collection: Category::VALUES.map { |cat| [Category.humanise(cat), cat] }
      },
      {
        label: 'Unit Cost',
        type: :range,
        attribute: :unit_cost
      },
      {
        label: 'Trusted Supplier?',
        type: :boolean,
        attribute: :purchase_supplier_trusted_eq,
        collection: [['Trusted', 'true'], ['Not Trusted', 'false']]
      }
    ]
  end

  def set_sorts
    # sort options - purchase date, price, product code, supplier name
    @sorts = [
      ['Recently Purchased', 'updated_at desc'],
      ['Oldest Purchased', 'updated_at asc'],
      ['Product Code (A-Z)', 'product_code asc'],
      ['Product Code (Z-A)', 'product_code desc'],
      ['Cost (Low to High)', 'unit_cost asc'],
      ['Cost (High to Low)', 'unit_cost desc'],
      ['Supplier (A-Z)', 'purchase_supplier_supplier_name asc'],
      ['Supplier (Z-A)', 'purchase_supplier_supplier_name desc']
    ]
  end
end
