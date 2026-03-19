# frozen_string_literal: true

class SuppliersController < ApplicationController
  def index
    @suppliers = Supplier.all
  end

  def show
  end

  def new; end

  def edit; end

  def search; end

  def upload; end

  def upload_csv
    # We don't care about the ActionDispatch:HTTP's contents, apart from the
    # file contained within it
    uploaded_file = params[:upload][:document]
    if uploaded_file.blank?
      redirect_to '/'
      return
    end

    # We don't care about the file name/metadata, we only want the data
    # contained within it
    uploaded_file_data = uploaded_file.path
    helpers.mass_csv_import(uploaded_file_data)
    # TODO: add success/failure message
    redirect_to '/suppliers'
  end
end
