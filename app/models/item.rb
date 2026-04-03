# == Schema Information
#
# Table name: items
#
#  id           :bigint           not null, primary key
#  description  :string           not null
#  discarded_at :datetime
#  product_code :string           not null
#  product_url  :string           not null
#  quantity     :decimal(, )      not null
#  unit_cost    :decimal(, )      not null
#  vat_included :boolean          not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  purchase_id  :bigint           not null
#
# Indexes
#
#  index_items_on_purchase_id  (purchase_id)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#
class Item < ApplicationRecord
  VAT = 20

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

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def calculate_item_total
    quantity * unit_cost * (vat_included ? VAT : 1)
  end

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

  def total_cost
    unless vat_included
      unit_cost * quantity * 1.2
    end
    unit_cost * quantity
  end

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
    %w[item_categories purchase]
  end
end
