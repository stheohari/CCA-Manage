# == Schema Information
#
# Table name: item_logs
#
#  id            :bigint           not null, primary key
#  field_changed :string
#  new_value     :string
#  old_value     :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  creator_id    :bigint
#  item_id       :bigint
#  purchase_id   :bigint
#
# Indexes
#
#  index_item_logs_on_creator_id   (creator_id)
#  index_item_logs_on_item_id      (item_id)
#  index_item_logs_on_purchase_id  (purchase_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (item_id => items.id)
#  fk_rails_...  (purchase_id => purchases.id)
#
require 'rails_helper'

RSpec.describe ItemLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
