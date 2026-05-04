# frozen_string_literal: true

# == Schema Information
#
# Table name: purchase_logs
#
#  id            :bigint           not null, primary key
#  comment       :string
#  field_changed :string           not null
#  new_value     :string           not null
#  old_value     :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  creator_id    :bigint           not null
#  purchase_id   :bigint           not null
#
# Indexes
#
#  index_purchase_logs_on_creator_id   (creator_id)
#  index_purchase_logs_on_purchase_id  (purchase_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (purchase_id => purchases.id)
#

# Audit log for changes to purchase fields. Created automatically by the
# LogChanges concern whenever a purchase is updated.
# Records the field changed, old value, new value, and who made the change.

class PurchaseLog < ApplicationRecord
  belongs_to :purchase
  belongs_to :creator, class_name: 'User'
end
