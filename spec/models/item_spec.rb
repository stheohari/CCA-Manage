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
require 'rails_helper'

RSpec.describe Item, type: :model do
end
