# frozen_string_literal: true

# == Schema Information
#
# Table name: item_categories
#
#  category     :string           not null, primary key
#  discarded_at :datetime
#  kind         :string           default("predefined"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  item_id      :bigint           not null, primary key
#
# Indexes
#
#  index_item_categories_on_category  (category)
#  index_item_categories_on_item_id   (item_id)
#  index_item_categories_on_kind      (kind)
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

  describe 'kind' do
    it 'requires a kind' do
      ic = build(:item_category, item: item, kind: nil)
      expect(ic).not_to be_valid
      expect(ic.errors[:kind]).to include("can't be blank")
    end

    it 'rejects a kind outside the allowed set' do
      ic = build(:item_category, item: item, kind: 'nonsense')
      expect(ic).not_to be_valid
      expect(ic.errors[:kind]).to include('is not included in the list')
    end

    it 'defaults to predefined' do
      expect(described_class.new.kind).to eq('predefined')
    end
  end

  describe 'category validation by kind' do
    it 'requires a predefined category to be in the Category enum' do
      ic = build(:item_category, item: item, kind: 'predefined', category: 'not_real')
      expect(ic).not_to be_valid
      expect(ic.errors[:category]).to include('is not included in the list')
    end

    it 'allows a custom category to be free text' do
      ic = build(:item_category, item: item, kind: 'custom', category: 'Robotics-Junior')
      expect(ic).to be_valid
    end

    it 'caps a custom category at 50 characters' do
      expect(build(:item_category, item: item, kind: 'custom', category: 'a' * 50)).to be_valid
      too_long = build(:item_category, item: item, kind: 'custom', category: 'a' * 51)
      expect(too_long).not_to be_valid
      expect(too_long.errors[:category]).to be_present
    end
  end

  describe 'kind scopes and predicates' do
    let!(:predef) { create(:item_category, item: item, kind: 'predefined', category: Category::ELECTRICAL) }
    let!(:custom) { create(:item_category, :custom, item: item, category: 'Bespoke') }

    it '.predefined returns only predefined rows' do
      expect(described_class.predefined).to include(predef)
      expect(described_class.predefined).not_to include(custom)
    end

    it '.custom returns only custom rows' do
      expect(described_class.custom).to include(custom)
      expect(described_class.custom).not_to include(predef)
    end

    it '#predefined? / #custom? reflect the kind' do
      expect(predef).to be_predefined
      expect(predef).not_to be_custom
      expect(custom).to be_custom
      expect(custom).not_to be_predefined
    end
  end

  describe '#display_name' do
    it 'humanises a predefined category' do
      ic = build(:item_category, item: item, kind: 'predefined', category: Category::ELECTRICAL)
      expect(ic.display_name).to eq(Category.humanise(Category::ELECTRICAL))
    end

    it 'shows a custom category exactly as typed' do
      ic = build(:item_category, item: item, kind: 'custom', category: 'My Thing')
      expect(ic.display_name).to eq('My Thing')
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists category and kind' do
      expect(described_class.ransackable_attributes).to eq(%w[category kind])
    end
  end
end
