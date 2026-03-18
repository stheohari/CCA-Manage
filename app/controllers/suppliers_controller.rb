# frozen_string_literal: true

class SuppliersController < ApplicationController
  before_action :set_supplier, only: %i[show edit]
  def index
    @suppliers = Supplier.all
  end

  def show; end

  def edit; end

  def upload; end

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
    helpers.mass_csv_import(uploaded_file_data)
    # TODO: add success/failure message
    redirect_to suppliers_path, notice: I18n.t('upload.success')
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_supplier
    @supplier = Supplier.find(params.expect(:id))
  end

  # Only allow a list of trusted parameters through.
  def product_params
    params.expect(product: %i[name description cost category_id])
  end
end
