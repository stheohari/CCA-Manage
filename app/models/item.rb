# == Schema Information
#
# Table name: items
#
#  id           :bigint           not null, primary key
#  description  :string
#  discarded_at :datetime
#  product_code :string
#  product_url  :string
#  quantity     :decimal(, )
#  unit_cost    :decimal(, )
#  vat_included :boolean
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  purchase_id  :bigint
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
  include ItemLogChanges
  include LogChanges

  belongs_to :purchase

  has_many :item_categories
  has_many :item_logs

  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # Searchable attributes of the items table
  def self.ransackable_attributes(auth_object = nil)
    %w[description product_code unit_cost created_at updated_at]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(auth_object = nil)
    %w[item_categories purchase]
  end

end
