# frozen_string_literal: true

# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  comment       :string
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string           not null
#  trusted       :boolean          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_lower_supplier_code_prefix  (lower((supplier_code)::text) text_pattern_ops)
#  index_suppliers_on_lower_supplier_name_prefix  (lower((supplier_name)::text) text_pattern_ops)
#  index_suppliers_on_supplier_code               (supplier_code) UNIQUE
#  index_suppliers_on_supplier_name_trgm          (supplier_name) USING gin
#  index_suppliers_on_trusted                     (trusted)
#

# A supplier (vendor) that students can select when submitting purchase requests.
# Trusted suppliers are imported via CSV from the university's SAP system (~18,000 entries).
# Non-trusted suppliers are created during purchase submission with a justification reason.
# Uses soft-delete (discarded_at). Changes tracked via SupplierLog.
# Supplier codes are unique; names can be duplicated (e.g. same company, different regions).

class Supplier < ApplicationRecord
  include LogChanges

  has_many :purchases
  has_many :supplier_logs

  validates :supplier_name, presence: true
  validates :supplier_code, presence: true, uniqueness: true
  validates :trusted, inclusion: { in: [true, false] }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # Looks up active supplier by prefix of supplier_name or supplier_code.
  # Powers the autocomplete on the purchase form (REQ-10).
  # Limited to `rows` results; sanitises the input first.
  #
  # @param name [String] the user's typed search prefix
  # @param rows [Integer] how many results to return
  # @return [ActiveRecord::Relation<Supplier>] matching active suppliers
  def self.search_name(name, rows)
    safe_name = sanitize_sql_like(name.to_s.strip)
    return [] if safe_name.blank?

    lower_prefix = "#{safe_name.downcase}%"

    Supplier
      .active
      .select(:id, :supplier_name, :supplier_code, :trusted, :comment)
      .where('LOWER(supplier_name) LIKE ? OR LOWER(supplier_code) LIKE ?', lower_prefix, lower_prefix)
      .limit(rows)
  end

  # The most recently updated purchase that used this supplier (REQ-10D).
  # Shown on the supplier detail view to indicate recency of use.
  # Returns nil if no purchase has ever used this supplier.
  #
  # @return [Purchase, nil] the most recent purchase, or nil
  def last_used
    purchases.order(updated_at: :desc).first
  end

  ransacker :supplier_created_at_date, type: :date do
    Arel.sql('suppliers.created_at::date')
  end

  # Searchable attributes of the suppliers table
  def self.ransackable_attributes(_auth_object = nil)
    %w[supplier_code supplier_name trusted supplier_created_at_date]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(_auth_object = nil)
    %w[]
  end
end
