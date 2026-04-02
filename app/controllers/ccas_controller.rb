# frozen_string_literal: true

class CcasController < ApplicationController
  before_action :authenticate_user!

  def show; end

  def purchases
    if @user_cca.blank?
      redirect_to(
        '/',
        alert: "You are not currently assigned to any CCAs.
                Contact a system admin if this is unexpected."
      )
      return
    end

    cca_purchases = @user_cca.purchases
    @q = Item.active.where(purchase_id: cca_purchases.ids).includes(:item_categories, purchase: :supplier,
                              purchase: :cca).ransack(params[:q])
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

  private

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end
end
