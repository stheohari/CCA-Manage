# frozen_string_literal: true

require 'rails_helper'
require 'tempfile'

RSpec.describe CsvHelper, type: :helper do
  describe 'mass_import' do
    let(:csv_path) do
      file = Tempfile.new(['suppliers', '.csv'])
      file.write("supplier_code,supplier_name,trusted\n")
      file.write("DUP-1,First Insert,True\n")
      file.write("DUP-1,Second Same Code,True\n")
      file.write("UNIQ-2,Unique Supplier,True\n")
      file.close
      file.path
    end

    it 'counts the duplicate code as a failure rather than importing twice' do
      success, failures = helper.send(:mass_import, csv_path)
      expect(success).to eq(2)
      expect(failures).to eq(1)
    end
  end
end
