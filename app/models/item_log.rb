# frozen_string_literal: true

# == Schema Information
#
# Table name: item_logs
#
#  id            :bigint           not null, primary key
#  field_changed :string           not null
#  new_value     :string           not null
#  old_value     :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  creator_id    :bigint           not null
#  item_id       :bigint           not null
#
# Indexes
#
#  index_item_logs_on_creator_id  (creator_id)
#  index_item_logs_on_item_id     (item_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (item_id => items.id)
#

# Audit log for changes to item fields. Created automatically by the
# LogChanges concern whenever an item is updated.
# Records the field changed, old value, new value, and who made the change.

class ItemLog < ApplicationRecord
  belongs_to :item
  belongs_to :creator, class_name: 'User'
end
