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

  scope :active, -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  # I didn't know how to do the validation so googled it - this page showed me
  # how to do it. Since modified with RuboCop to bring it a bit more up to date
  # -- Source - https://stackoverflow.com/a/32474012
  # -- Posted by Tim Kretschmer, modified by community. See post 'Timeline' for change history
  # -- Retrieved 2026-03-18, License - CC BY-SA 3.0
  validates :supplier_code, uniqueness: true
  validates :supplier_code, uniqueness: { scope: :supplier_name }
  validates :supplier_code, uniqueness: { scope: :trusted }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  def self.search_name(name, rows)
    safe_name = sanitize_sql_like(CGI.unescape_uri_component(name))
    returned_rows = rows

    # TODO: Change this where lookup to not use string interpolation
    #  Whilst I know that it uses the SQL sanitization above, still probably
    #  better to avoid using an unsafe method if possible
    Supplier
      .active
      .select(
        :id, :supplier_name, :supplier_code, :trusted
      )
      .where!(
        'supplier_name ILIKE ?', "#{safe_name}%"
      )
      .or(Supplier
              .active
              .select(:id, :supplier_name, :supplier_code, :trusted)
              .where!('supplier_code ILIKE ?', "#{safe_name}%")
        )
        .first(returned_rows)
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
