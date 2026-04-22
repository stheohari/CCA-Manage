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
  let(:item)    { create(:item) }
  let(:creator) { create(:user) }

  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build(:item_category, item: item)).to be_valid
    end

    it 'requires a category' do
      ic = build(:item_category, item: item, category: nil)
      expect(ic).not_to be_valid
      expect(ic.errors[:category]).to include("can't be blank")
    end

    it 'rejects a category outside the Category enum' do
      ic = build(:item_category, item: item, category: 'not_a_real_category')
      expect(ic).not_to be_valid
      expect(ic.errors[:category]).to include('is not included in the list')
    end

    it 'accepts every Category enum value' do
      Category.all.each do |cat|
        ic = build(:item_category, item: item, category: cat)
        expect(ic).to be_valid, "expected #{cat.inspect} to be valid"
      end
    end
  end

  describe 'associations' do
    it 'belongs to an item' do
      expect(described_class.reflect_on_association(:item).macro).to eq(:belongs_to)
    end
  end

  describe 'scopes' do
    let!(:active) { create(:item_category, item: item, category: Category::ELECTRICAL) }
    let!(:discarded) do
      ic = create(:item_category, item: item, category: Category::MECHANICAL)
      ic.update_columns(discarded_at: Time.current)
      ic
    end

    it '.active excludes discarded' do
      expect(described_class.active).to include(active)
      expect(described_class.active).not_to include(discarded)
    end

    it '.discarded includes only discarded' do
      expect(described_class.discarded).to include(discarded)
      expect(described_class.discarded).not_to include(active)
    end
  end

  describe 'audit trail (LogChanges concern)' do
    it 'writes an ItemLog row when a category is created' do
      expect {
        described_class.create!(item: item, category: Category::SOFTWARE, log_creator_id: creator.id)
      }.to change(ItemLog, :count).by(1)

      log = ItemLog.order(:created_at).last
      expect(log.item_id).to       eq(item.id)
      expect(log.creator_id).to    eq(creator.id)
      expect(log.field_changed).to eq('categories')
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists only category' do
      expect(described_class.ransackable_attributes).to eq(%w[category])
    end
  end
end
