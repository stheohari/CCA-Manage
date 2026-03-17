# frozen_string_literal: true

# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  discarded_at  :datetime
#  supplier_code :string
#  supplier_name :string
#  trusted       :boolean
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_trusted  (trusted)
#
class Supplier < ApplicationRecord
  include LogChanges

  has_many :purchases
  has_many :supplier_logs

  scope :active, -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  def mass_csv_import(csv_file)
    # TODO: implement file check
    mass_import csv_file
  end

  private

  def mass_import(csv_file)
    # References:
    # https://github.com/tilo/smarter_csv/blob/main/docs/migrating_from_csv.md#row-by-row-iteration
    # https://mattboldt.com/importing-massive-data-into-rails/

    # TODO: implement slicing - will slow things down as it'll mean more than
    #  one SQL query, but will make it work for insane files (100k+ lines)
    items = []
    SmarterCSV.each(csv_file) do |row|
      items << row
    end

    Supplier.import(items)

    true
  end
end
