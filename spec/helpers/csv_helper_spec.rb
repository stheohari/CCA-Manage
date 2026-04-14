# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CsvHelper, type: :helper do
  describe '#mass_csv_import_suppliers' do
    let(:valid_csv_path) { Rails.root.join('spec/features/testfiles/normal.csv') }
    let(:empty_csv_path) { Rails.root.join('spec/features/testfiles/broken/empty.csv') }

    it 'imports suppliers from a valid CSV file' do
      file = Rack::Test::UploadedFile.new(valid_csv_path, 'text/csv')
      result = helper.mass_csv_import_suppliers(file)
      expect(result).to be_an(Array)
      expect(result[0]).to be true
    end

    it 'handles empty CSV file' do
      file = Rack::Test::UploadedFile.new(empty_csv_path, 'text/csv')
      result = helper.mass_csv_import_suppliers(file)
      expect(result).to be_an(Array)
      expect(result[0]).to be false
    end
  end
end
