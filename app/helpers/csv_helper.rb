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
    SmarterCSV.each(csv_file) do |row|
      puts row
      items << row
    end

    Supplier.import(items)
  end
end
