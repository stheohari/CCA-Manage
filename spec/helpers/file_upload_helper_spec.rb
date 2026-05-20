# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FileUploadHelper do
  let(:upload) do
    ActionDispatch::Http::UploadedFile.new(
      tempfile: Tempfile.new('helper-spec'),
      filename: 'test.csv',
      type: 'text/csv'
    )
  end

  describe '#get_uploaded_file' do
    it 'returns the on disk path of the uploaded document' do
      params = ActionController::Parameters.new(upload: { document: upload })
      expect(helper.get_uploaded_file(params)).to eq(upload.path)
    end
  end

  describe '#get_uploaded_files' do
    it 'returns every UploadedFile in the list' do
      another = ActionDispatch::Http::UploadedFile.new(
        tempfile: Tempfile.new('helper-spec-2'),
        filename: 'b.csv'
      )
      params = ActionController::Parameters.new(upload: { document: [upload, another] })
      expect(helper.get_uploaded_files(params)).to contain_exactly(upload, another)
    end

    it 'silently drops any non UploadedFile entries (the stray blank string)' do
      params = ActionController::Parameters.new(upload: { document: ['', upload] })
      expect(helper.get_uploaded_files(params)).to contain_exactly(upload)
    end
  end

  describe '#uploaded_file_exists_in_params?' do
    it 'returns false when params is nil' do
      expect(helper.uploaded_file_exists_in_params?(nil)).to be false
    end

    it 'returns false when the :upload key is missing' do
      params = ActionController::Parameters.new(other: 'x')
      expect(helper.uploaded_file_exists_in_params?(params)).to be false
    end

    it 'returns false when the :upload value is nil' do
      params = ActionController::Parameters.new(upload: nil)
      expect(helper.uploaded_file_exists_in_params?(params)).to be false
    end

    it 'returns false when the :document key is missing' do
      params = ActionController::Parameters.new(upload: { other: 'x' })
      expect(helper.uploaded_file_exists_in_params?(params)).to be false
    end

    it 'returns false when the document value is nil' do
      params = ActionController::Parameters.new(upload: { document: nil })
      expect(helper.uploaded_file_exists_in_params?(params)).to be false
    end

    it 'returns true for a single uploaded file' do
      params = ActionController::Parameters.new(upload: { document: upload })
      expect(helper.uploaded_file_exists_in_params?(params)).to be true
    end

    it 'returns true when an array contains at least one uploaded file' do
      params = ActionController::Parameters.new(upload: { document: ['', upload] })
      expect(helper.uploaded_file_exists_in_params?(params)).to be true
    end

    it 'returns false when an array has no real upload entries' do
      params = ActionController::Parameters.new(upload: { document: ['', ''] })
      expect(helper.uploaded_file_exists_in_params?(params)).to be false
    end
  end
end
