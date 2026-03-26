# frozen_string_literal: true

# Controller for handling everything related to managing Suppliers in the system
# Handles the CRUD operations, as well as CSV uploading functionality.
class SuppliersController < ApplicationController
  include Pagy::Method
  before_action :set_supplier, only: %i[show edit update destroy]

  def index
    @q = Supplier.active.ransack(params[:q])
    @q.sorts = 'updated_at desc' if @q.sorts.empty?

    @suppliers = @q.result
    @pagy, @suppliers = pagy(@suppliers, limit: 10)

    # search contains supplier code or supplier name
    @searches = [:supplier_code_or_supplier_name_cont]
    @search_placeholder = 'Search suppliers...'

    @filters = [
      {
        label: 'Trusted Supplier',
        type: :boolean,
        attribute: :trusted_eq,
        collection: [['Trusted', 'true'], ['Not Trusted', 'false']]
      }
    ]

    set_sorts
  end

  def show; end

  def new
    @supplier = Supplier.new
  end

  def edit; end

  def create
    @supplier = Supplier.new(supplier_params)

    if @supplier.save
      redirect_to suppliers_path(list_params),
                  notice: I18n.t('create.success'),
                  status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @supplier.log_creator_id = current_user.id

    if @supplier.update(supplier_params)
      redirect_to suppliers_path(list_params),
                  notice: I18n.t('update.success'),
                  status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @supplier.destroy!
    redirect_to suppliers_path(list_params),
                notice: I18n.t('delete.success'),
                status: :see_other
  end

  def upload; end

  def upload_csv
    if uploaded_file_exists?(params)
      # We don't care about the ActionDispatch:HTTP's contents, apart from the
      # file contained within it. We also don't care about the file
      # name/metadata, we only want the data contained within it.
      success, notice = helpers.mass_csv_import_suppliers(get_uploaded_file(params))

      if success
        redirect_to suppliers_path, notice: notice
      else
        flash.now[:alert] = notice
        render :upload, status: :unprocessable_content
      end
    else
      flash.now[:alert] = I18n.t('upload.must-select-file')
      render :upload, status: :unprocessable_content
    end
  end

  def complete
    search_string = params[:search_string]
    search_string = '' if search_string.nil?
    rows = Supplier.search_name(search_string)
    render json: rows
  end
end
