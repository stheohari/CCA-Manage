# frozen_string_literal: true

# require 'app/models/supplier'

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

  # Searchable attributes of the suppliers table
  def self.ransackable_attributes(auth_object = nil)
    %w[supplier_name supplier_code trusted]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[supplier_logs purchases]
  end
end
