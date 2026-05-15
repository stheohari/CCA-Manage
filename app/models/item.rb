# == Schema Information
#
# Table name: items
#
#  id              :bigint           not null, primary key
#  custom_category :string
#  description     :string           not null
#  discarded_at    :datetime
#  product_code    :string           not null
#  product_url     :string           not null
#  quantity        :decimal(, )      not null
#  unit_cost       :decimal(, )      not null
#  vat_included    :boolean          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  purchase_id     :bigint           not null
#
# Indexes
#
#  index_items_on_description_trgm   (description) USING gin
#  index_items_on_product_code_trgm  (product_code) USING gin
#  index_items_on_purchase_id        (purchase_id)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#

# A line item within a purchase request.
# Each purchase can have multiple items (no fixed limit).
# Total cost is calculated as quantity * unit_cost (* 1.2 if VAT not included).
#
# Items use soft-delete (discarded_at) to maintain audit trail.
# Changes are tracked via ItemLog through the LogChanges concern.

class Item < ApplicationRecord
  FIXED_VAT = 1.2

  include ItemLogChanges
  include LogChanges

  belongs_to :purchase
  has_many :item_categories
  has_many :item_logs

  validates :description, presence: true
  validates :product_code, presence: true
  validates :product_url, presence: true
  validates :quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :vat_included, inclusion: { in: [true, false] }
  validates :custom_category, length: { maximum: 50 }, allow_blank: true

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  # for filtering to work properly
  has_many :active_item_categories, -> { where(discarded_at: nil) }, class_name: 'ItemCategory'

  def destroy
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  # Total cost of this line item.
  # Multiplies by 1.2 when VAT is not already included in unit_cost.
  # VAT is fixed at 20% per REQ-31.
  #
  # @return [Numeric] line total in pounds
  def total_cost
    return unit_cost * quantity * FIXED_VAT unless vat_included

    unit_cost * quantity
  end

  # Returns the hostname portion of the product URL for compact display
  # in tables and cards (e.g. "amazon.co.uk" instead of the full link).
  #
  # @return [String] the hostname of product_url
  def link_without_protocol_and_path
    url = URI(product_url)
    url.hostname
  end
  # Searchable attributes of the items table
  def self.ransackable_attributes(_auth_object = nil)
    %w[description product_code unit_cost created_at updated_at]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(_auth_object = nil)
    %w[active_item_categories item_categories purchase]
  end
end
