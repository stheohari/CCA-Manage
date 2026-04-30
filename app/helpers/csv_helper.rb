# frozen_string_literal: true

require 'pathname'

# Module to facilitate handling of CSV files, without having to do it all in the
# Supplier controller. Public method takes a CSV file that's been uploaded with
# ActionDispatch::HTTP::UploadedFile and processes it, efficiently importing
# the suppliers contained within that table, or returns an error if not possible.
module CsvHelper
  def mass_csv_import_suppliers(csv_file)
    if valid_file?(csv_file)
      successes, failures = mass_import csv_file
      msg = if failures.nonzero?
              "File uploaded successfully, #{successes} added, #{failures} skipped."
            else
              I18n.t('suppliers.upload.success')
            end
      [true, msg]
    else
      [false, get_error_message(csv_file)]
    end
  end

  private

  def valid_file?(file)
    fp = Pathname.new(file)
    valid_extension = File.extname(fp).eql?('.csv')
    fp.exist? && fp.readable? && fp.file? && !fp.empty? && valid_extension
  end

  def get_error_message(csv_file)
    fp = Pathname.new(csv_file)
    if !fp.exist?
      I18n.t('suppliers.upload.doesnt-exist')
    elsif !fp.file?
      I18n.t('suppliers.upload.not-file')
    elsif !fp.readable?
      I18n.t('suppliers.upload.not-readable')
    elsif !File.extname(fp).eql?('.csv')
      I18n.t('suppliers.upload.invalid-extension')
    elsif fp.empty?
      I18n.t('suppliers.upload.empty-file')
    else
      I18n.t('suppliers.upload.unknown-error')
    end
  end

  def mass_import(csv_file)
    # References:
    # https://github.com/tilo/smarter_csv/blob/main/docs/migrating_from_csv.md#row-by-row-iteration
    # https://mattboldt.com/importing-massive-data-into-rails/

    # Using a set allows us to check for duplicates nicely
    items = Set.new
    success = 0
    failures = 0

    File.open(csv_file, 'rb:bom|utf-8') do |f|
      SmarterCSV.process(f) do |chunk|
        chunk.each do |row|
          if row[:supplier_code].nil? || row[:supplier_name].nil?
            failures += 1
            next
          end

          # Duplicates within the same file protection
          if items.include?(row[:supplier_code])
            failures += 1
          else
            row[:trusted] = false if row[:trusted].nil?
            success += 1
            items << row
          end
        end
      end
    end

    # This method is resistant to SQL injection attacks and successfully escapes
    # all SQL that could cause problems. The downside is that this doesn't stop
    # the problem entirely, due to the potentiality of unsafe SQL reads from the
    # table.
    Supplier.import items.to_a, validate: true, on_duplicate_key_update: {
      conflict_target: [:supplier_code], columns: [:supplier_name]
    }
    [success, failures]
  end
end
