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

    cca_purchase_ids = @user_cca.purchases.pluck(:id)
    completed_step_ids = ApprovalStep.where(stage: [Stage::ORDER_PLACED, Stage::ORDER_APPROVED]).pluck(:id)

    @q = Item.joins(:purchase).where(
      purchases: {
        id: cca_purchase_ids,
        approval_step_id: completed_step_ids
      }
    ).includes(
      :item_categories,
      purchase: [:supplier, :approval_steps, { items: :item_categories }]
    ).ransack(params[:q])
    @q.sorts = 'updated_at desc' if @q.sorts.empty?

    @items = @q.result(distinct: true)
    @pagy, @items = pagy(@items)
    @purchases = @items.map(&:purchase).uniq

    # TODO: refit filters, searches, sorts for purchases page instead of items

    # search contains item.description or item.purchase.supplier.supplier_name
    @searches = [:description_or_purchase_supplier_supplier_name_cont]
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
        label: 'Total Cost',
        type: :range,
        attribute: :unit_cost
      },
      {
        label: 'Trusted Supplier',
        type: :boolean,
        attribute: :purchase_supplier_trusted_eq,
        collection: [%w[Trusted true], ['Not Trusted', 'false']]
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
