# frozen_string_literal: true

# Helpers for safely pulling uploaded files out of form params.
# Used by the CCA-import and supplier-CSV upload flows
module FileUploadHelper
  # Returns the on disk path of a single uploaded file from the request
  # params. Expects exactly one file under `params[:upload][:document]`.
  # Used by single-file upload flows (e.g. the supplier CSV import).
  #
  # @param params [ActionController::Parameters] the request params
  # @return [String] the temp file path of the uploaded document
  def get_uploaded_file(params)
    params[:upload][:document].path
  end

  # Returns all uploaded files from a multi file form upload, filtering
  # out any non-UploadedFile values (such as the stray blank string the
  # framework occasionally prepends to the list during manual testing).
  # Used by the CCA bulk-import flow.
  #
  # @param params [ActionController::Parameters] the request params
  # @return [Array<ActionDispatch::Http::UploadedFile>] list of uploaded
  #   files (may be empty)
  def get_uploaded_files(params)
    files = []
    params[:upload][:document].each do |file|
      # Need to do this as (in manual testing) it has a habit of adding
      # a blank string at the start of the list of files
      next unless file.is_a? ActionDispatch::Http::UploadedFile

      files << file
    end
    files
  end

  # Checks whether the request params contain a real uploaded file.
  # Returns false (rather than raising) if anything along the way is
  # missing or nil, so callers can guard against malformed uploads
  # without `rescue`.
  #
  # @param params [ActionController::Parameters, nil] the request params
  # @return [Boolean] true if a real upload exists at
  #   `params[:upload][:document]`
  def uploaded_file_exists_in_params?(params)
    return false if params.nil?
    return false unless params.key?(:upload)
    return false if params[:upload].nil?
    return false unless params[:upload].key?(:document)

    doc = params[:upload][:document]
    return false if doc.nil?
    return doc.any? { |f| f.respond_to?(:path) } if doc.is_a?(Array)

    doc.respond_to?(:path)
  end
end
