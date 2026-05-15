# frozen_string_literal: true

# Small helpers for unwrapping uploaded file params in controllers
# that accept multi-file uploads (currently the CCA xlsx import and
# the supplier CSV upload).
#
# `get_uploaded_file` returns one file path.
# `get_uploaded_files` returns an array, tolerant of the way
# multi-file form params sometimes include blank entries.
module FileUploadHelper

  def get_uploaded_file(params)
    params[:upload][:document].path
  end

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

  # Make sure that the uploaded file exists, as things will crash and burn if it
  # doesn't.
  # Takes the HTTP request parameters, and looks within them to see if there's
  # the uploaded file and the information needed from it.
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
