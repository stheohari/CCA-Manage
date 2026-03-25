# frozen_string_literal: true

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
require 'rails_helper'

RSpec.describe Item, type: :model do
end
