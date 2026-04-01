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
require 'rails_helper'

RSpec.describe ItemLog do
  it 'belongs to an item' do
    expect(described_class.reflect_on_association(:item).macro).to eq(:belongs_to)
  end
end
