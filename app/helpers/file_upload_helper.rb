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
    return false if params[:upload][:document].nil?
    return false unless params[:upload][:document].respond_to?(:path)

    true
  end
end
