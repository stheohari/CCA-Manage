# frozen_string_literal: true

require 'pathname'

module CsvHelper
  def mass_csv_import(csv_file)
    if valid_file?(csv_file)
      successes, failures = mass_import csv_file
      msg = if failures.nonzero?
              "File uploaded successfully, #{successes} successes, #{failures} skipped."
            else
              I18n.t('upload.success')
            end
      [true, msg]
    else
      [false, get_error_message(csv_file)]
    end
  end

  private

  def valid_file?(file)
    fp = Pathname.new(file)
    fp.exist? && fp.readable? && fp.file? && !fp.empty?
  end

  def get_error_message(csv_file)
    fp = Pathname.new(csv_file)
    if !fp.exist?
      I18n.t('upload.doesnt-exist')
    elsif !fp.file?
      I18n.t('upload.not-file')
    elsif !fp.readable?
      I18n.t('upload.not-readable')
    elsif fp.empty?
      I18n.t('upload.empty-file')
    else
      I18n.t('upload.unknown-error')
    end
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
    end

    Supplier.import items, validate: true, on_duplicate_key_update: {
      conflict_target: [:supplier_code], columns: [:supplier_name]
    }
    [new, duplicates]
  end
end
