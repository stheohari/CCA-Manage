# frozen_string_literal: true

class ItemsController < ApplicationController
  # GET items/ (global purchases page)
  def index
    # !!! THIS SHOULD ONLY BE DISPLAYING PRODUCTS THAT ARE AT THE ORDERED STAGE

    @q = Item.active.includes(:item_categories, purchase: :supplier, purchase: :cca).ransack(params[:q])
    @q.sorts = 'updated_at desc' if @q.sorts.empty?

    @items = @q.result
    @pagy, @items = pagy(@items)

    # search contains item.product_code or item.purchase.supplier.supplier_name
    @searches = [:product_code_or_purchase_supplier_supplier_name_cont]
    @search_placeholder = 'Search suppliers/products...'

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

  respond_to do |format|
    format.html
    format.xlsx {
      response.headers[
        'Content-Disposition'
      ] = 'attachment; filename=global-purchases.xlsx'
    }
  end
end
