# frozen_string_literal: true

class PurchasesController < ApplicationController
  def index
    @purchases = Purchase.all
  end
  # TODO: STORE OTHER SUPPLIER REASONS IN DB


  # params eg:
  # cca=Choose+CCA&
  # budget=Choose+Budget&
  # no_of_items=&
  # purpose=&
  # supplier=&
  # other_supplier=&
  # other_supplier_code=&
  # supplier_reason=&
  # description_1=&
  # item_cost_1=&
  # item_url_1=&
  # quantity_1=&
  # unit_cost_1=&
  # vat_included_1=Choose+option&
  # description_2=&
  # item_name_2=&
  # item_cost_2=&
  # item_url_2=&
  # quantity_2=&
  # unit_cost_2=&
  # vat_included_2=Choose+option&
  # description_3=&item_name_3=&
  # item_cost_3=&item_url_3=&
  # quantity_3=&unit_cost_3=&
  # vat_included_3=Choose+option
  def new
    @categories = Category.all.map do |value|
      {
        value: value,
        text: Category.humanise(value)
      }
    end
    puts @categories

    @purchase = Purchase.new

    @purchase.requestor = current_user
    @purchase.cca = params[:cca]
    @purchase.budget = params[:budget]
    @purchase.purpose = params[:purpose]

    if params[:other_supplier]
      @supplier = Supplier.new
      @supplier.name = params[:other_supplier]
      @supplier.supplier_code = params[:other_supplier_code]
      @supplier.trusted = false
      # @supplier.reason = params[:supplier_reason] ???
      @supplier.save!
      @purchase.supplier = @supplier
    else
      @purchase.supplier = Supplier.find_by(supplier_code: params[:supplier])
    end

    item_indices = params.keys.map do |key|
      key.match(/_(\d+)$/)&.captures&.first
    end.compact.uniq

    item_indices.each do |index|
      item_attributes = {
        description: params["description_#{index}"],
        product_code: params["product_code_#{index}"],
        product_url: params["item_url_#{index}"],
        quantity: params["quantity_#{index}"],
        unit_cost: params["unit_cost#{index}"],
        vat_included: params["vat_included_#{index}"]
      }

      @purchase.items.build(item_attributes)
    end

    if @purchase.save
      redirect_to @purchase, notice: "Purchase and items created successfully."
    else
      render :new
    end
  end
end
