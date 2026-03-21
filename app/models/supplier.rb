# frozen_string_literal: true

# require 'app/models/supplier'

# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string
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

  validates :supplier_code, uniqueness: true
  validates :supplier_code, uniqueness: { scope: :supplier_name }
  validates :supplier_code, uniqueness: { scope: :trusted }

  # -- Source - https://stackoverflow.com/a/32474012
  # -- Posted by Tim Kretschmer, modified by community. See post 'Timeline' for change history
  # -- Retrieved 2026-03-18, License - CC BY-SA 3.0
  #
  # validates_uniqueness_of :personal_id, :scope => :cost_center_id


  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # Searchable attributes of the suppliers table
  def self.ransackable_attributes(auth_object = nil)
    %w[supplier_code supplier_name trusted]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(auth_object = nil)
    %w[]
  end
end
