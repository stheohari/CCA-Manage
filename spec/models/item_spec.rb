# == Schema Information
#
# Table name: items
#
#  id           :bigint           not null, primary key
#  currency     :string           default("GBP")
#  description  :string
#  product_code :string
#  product_url  :string
#  quantity     :decimal(, )
#  removed_at   :datetime
#  unit_cost    :decimal(, )
#  vat_included :boolean
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  purchase_id  :bigint
#
# Indexes
#
#  index_items_on_purchase_id  (purchase_id)
#  index_items_on_removed_at   (removed_at)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#
require 'rails_helper'

RSpec.describe Item, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
