# frozen_string_literal: true

require '../helpers/application_helper'

class SuppliersController < ApplicationController

  def index; end

  def upload_csv
    uploaded_file = params[:csv_file]
    return unless uploaded_file.present?

    # We don't care about the file name/metadata, we only want the data
    # contained within it
    # This StackOverflow post implies that this is the right thing to do when
    # processing the file: https://stackoverflow.com/a/22557728
    uploaded_file_data = uploaded_file.tempfile
    # TODO: Ensure this wants *just* the file data and not the rest of the info
    Supplier.mass_csv_import(uploaded_file_data)
  end

end