# frozen_string_literal: true

class SuppliersController < ApplicationController
  before_action :set_supplier, only: %i[show edit destroy]
  def index
    @q = Supplier.active.ransack(params[:q])
    @q.sorts = 'updated_at desc' if @q.sorts.empty?

    @suppliers = @q.result
    @pagy, @suppliers = pagy(@suppliers)

    # search contains item.product_code or item.purchase.supplier.supplier_name
    @searches = [:supplier_code_or_supplier_name_cont]
    # @searches = [:product_code_or_purchase_supplier_supplier_name_cont]

    @filters = ['Trusted Supplier']

    set_sorts
  end

  def show; end

  def edit; end

  def upload; end

  def destroy
    @supplier.destroy!
    redirect_to suppliers_path, notice: I18n.t('delete.success'), status: :see_other
  end

  def upload_csv
    # We don't care about the ActionDispatch:HTTP's contents, apart from the
    # file contained within it
    uploaded_file = params[:upload][:document]
    if uploaded_file.blank?
      redirect_to
      return
    end

    # We don't care about the file name/metadata, we only want the data
    # contained within it
    uploaded_file_data = uploaded_file.path
    success, failures = helpers.mass_csv_import(uploaded_file_data)
    # TODO: add success/failure message
    if failures.nonzero?
      redirect_to suppliers_path,
                  notice: "File uploaded successfully, #{success} successes, #{failures} skipped."
    else
      redirect_to suppliers_path, notice: I18n.t('upload.success')
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_supplier
    @supplier = Supplier.find(params.expect(:id))
  end

  def set_sorts
    # sort options - supplier code, supplier name, trusted?
    @sorts = [
      ['Newest', 'updated_at desc'],
      ['Oldest', 'updated_at asc'],
      ['Code (A-Z)', 'supplier_code asc'],
      ['Code (Z-A)', 'supplier_code desc'],
      ['Name (A-Z)', 'supplier_name asc'],
      ['Name (Z-A)', 'supplier_name desc'],
      ['Trusted first', 'trusted desc'],
      ['Non-trusted first', 'trusted asc']
    ]
  end

  # Only allow a list of trusted parameters through.
  def product_params
    params.expect(product: %i[name description cost category_id])
  end
end
