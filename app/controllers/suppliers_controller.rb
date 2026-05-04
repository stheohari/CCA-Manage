# frozen_string_literal: true

# Controller for handling everything related to managing Suppliers in the system
# Handles the CRUD operations, as well as CSV uploading functionality.
class SuppliersController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!

  before_action :set_supplier, only: %i[show edit update destroy]

  def index
    authorize! :read, Supplier

    set_searches

    @q = Supplier.active.ransack(global_search_params)

    # sorts and pagination
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
    @q.sorts = 'supplier_code asc' if @q.sorts.empty?
    @pagy, @suppliers = pagy(@q.result, limit: result_limit)

    set_sorts
    set_filters

    # when deleting the only supplier on a page, redirect to the previous page to avoid issues
    if @pagy && @suppliers.empty? && @pagy.count.positive? && @pagy.page > 1
      redirect_to suppliers_path(list_params.merge(page: @pagy.last)) and return
    end
  end

  def show
    authorize! :read, @supplier
  end

  def new
    authorize! :import, Supplier
    @supplier = Supplier.new
  end

  def edit
    authorize! :import, @supplier
  end

  def create
    authorize! :import, Supplier
    @supplier = Supplier.new(supplier_params)

    if @supplier.save
      redirect_to suppliers_path(list_params),
                  notice: I18n.t('suppliers.create.success'),
                  status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    authorize! :import, @supplier
    @supplier.log_creator_id = current_user.id

    if @supplier.update(supplier_params)
      redirect_to suppliers_path(list_params),
                  notice: I18n.t('suppliers.update.success'),
                  status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! :import, @supplier
    @supplier.destroy!
    redirect_to suppliers_path(list_params),
                notice: I18n.t('suppliers.delete.success'),
                status: :see_other
  end

  def upload
    authorize! :import, Supplier
  end

  def upload_csv
    authorize! :import, Supplier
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
      flash.now[:alert] = I18n.t('suppliers.upload.must-select-file')
      render :upload, status: :unprocessable_content
    end
  end

  def complete
    search_string = params[:search_string].to_s.strip
    num_rows = params[:num_rows].to_i.positive? ? params[:num_rows].to_i : 10

    rows = Supplier.search_name(search_string, num_rows)
    render json: rows
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_supplier
    @supplier = Supplier.find(params.expect(:id))
  end

  def set_searches
    # search contains supplier code or supplier name
    @searches = [:supplier_code_or_supplier_name_cont]
    @search_placeholder = 'Search code/name...'
  end

  def set_filters
    @filters = [
      {
        label: 'Trusted Supplier',
        type: :boolean,
        attribute: :trusted_eq,
        collection: [['Trusted', 'true'], ['Not Trusted', 'false']]
      },
      {
        label: 'Date Created',
        type: :date_range,
        attribute: :supplier_created_at_date
      }
    ]
  end

  def set_sorts
    # sort options - supplier code, supplier name, trusted?, updated_at
    @sorts = [
      ['Supplier Code (A-Z)', 'supplier_code asc'],
      ['Supplier Code (Z-A)', 'supplier_code desc'],
      ['Supplier Name (A-Z)', 'supplier_name asc'],
      ['Supplier Name (Z-A)', 'supplier_name desc'],
      ['Trusted First', 'trusted desc'],
      ['Non-Trusted First', 'trusted asc'],
      ['Recently Updated', 'updated_at desc'],
      ['Oldest Updated', 'updated_at asc'],
      ['Recently Created', 'created_at desc'],
      ['Oldest Created', 'created_at asc']
    ]
  end

  # Only allow a list of trusted parameters through.
  def supplier_params
    params.expect(supplier: %i[supplier_code supplier_name trusted comment])
  end

  # Make sure that the uploaded file exists, as things will crash and burn if it
  # doesn't.
  # Takes the HTTP request parameters, and looks within them to see if there's
  # the uploaded file and the information needed from it.
  def uploaded_file_exists?(params)
    return false if params.nil?
    return false unless params.key?(:upload)
    return false if params[:upload].nil?
    return false unless params[:upload].key?(:document)
    return false if params[:upload][:document].nil?
    return false unless params[:upload][:document].respond_to?(:path)

    true
  end

  def get_uploaded_file(params)
    params[:upload][:document].path
  end

  def list_params
    {
      q: params[:q]&.to_unsafe_h,
      page: params[:page]
    }.compact_blank
  end

  helper_method :list_params
end
