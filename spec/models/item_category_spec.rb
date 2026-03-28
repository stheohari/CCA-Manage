# frozen_string_literal: true

# == Schema Information
#
# Table name: item_categories
#
#  category     :string           not null, primary key
#  discarded_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  item_id      :bigint           not null, primary key
#
# Indexes
#
#  index_item_categories_on_category  (category)
#  index_item_categories_on_item_id   (item_id)
#
# Foreign Keys
#
#  fk_rails_...  (item_id => items.id)
#
require 'rails_helper'

RSpec.describe ItemCategory do
  it 'belongs to an item' do
    expect(described_class.reflect_on_association(:item).macro).to eq(:belongs_to)
  end
end
