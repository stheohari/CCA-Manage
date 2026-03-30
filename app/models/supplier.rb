# frozen_string_literal: true

# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string           not null
#  trusted       :boolean          default(FALSE), not null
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

  def self.search_name(name)
    safe_name = sanitize_sql_like(CGI.unescape_uri_component(name))
    returned_rows = 10

    Supplier.active.select(
      :id, :supplier_name, :trusted
    ).where!(
      'supplier_name ILIKE ?', "#{safe_name}%"
    ).first(returned_rows)
  end

  # Searchable attributes of the suppliers table
  def self.ransackable_attributes(_auth_object = nil)
    %w[supplier_code supplier_name trusted]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(_auth_object = nil)
    %w[]
  end
end
