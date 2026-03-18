require 'pathname'

module CsvHelper
  def mass_csv_import(csv_file)
    valid_file?(csv_file)
    mass_import csv_file
  end

  private

  def valid_file?(file)
    fp = Pathname.new(file)
    fp.exist? && fp.readable? && fp.file? && !fp.empty?
  end

  def mass_import(csv_file)
    # References:
    # https://github.com/tilo/smarter_csv/blob/main/docs/migrating_from_csv.md#row-by-row-iteration
    # https://mattboldt.com/importing-massive-data-into-rails/
    items = []
    duplicates = 0
    new = 0
    SmarterCSV.each(csv_file) do |row|
      items << row
      # if Supplier.find_by(supplier_code: row[:supplier_code])
      #   duplicates += 1
      # else
      #   new += 1
      #   items << row
      # end
    end

    Supplier.import items, validate: true, on_duplicate_key_update: {
      conflict_target: [:supplier_code], columns: [:supplier_name]
    }
    [new, duplicates]
  end
end
