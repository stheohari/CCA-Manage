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

  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  private
  def mass_import(file_path)
    return false unless is_readable_file_path?(file_path)

    items = []
    CSV.foreach(file_path, headers: true) do |row|
      items << row.to_h
    end

    import(items)

    true
  end
end
