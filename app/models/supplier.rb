# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string           not null
#  trusted       :boolean          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_supplier_code  (supplier_code) UNIQUE
#  index_suppliers_on_trusted        (trusted)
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
  
  def self.search_name(name, rows)
    safe_name = sanitize_sql_like(CGI.unescape_uri_component(name))
    returned_rows = rows

    Supplier
      .active
      .select(:id, :supplier_name, :supplier_code, :trusted)
      .where!('supplier_name ILIKE ?', "#{safe_name}%")
      .or(Supplier
              .active
              .select(:id, :supplier_name, :supplier_code, :trusted)
              .where!('supplier_code ILIKE ?', "#{safe_name}%")
        )
        .first(returned_rows)
  end

  # Searchable attributes of the suppliers table
  def self.ransackable_attributes(auth_object = nil)
    %w[supplier_name trusted]
  end
end
