# frozen_string_literal: true

# == Schema Information
#
# Table name: items
#
#  id              :bigint           not null, primary key
#  custom_category :string
#  description     :string           not null
#  discarded_at    :datetime
#  product_code    :string           not null
#  product_url     :string           not null
#  quantity        :decimal(, )      not null
#  unit_cost       :decimal(, )      not null
#  vat_included    :boolean          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  purchase_id     :bigint           not null
#
# Indexes
#
#  index_items_on_description_trgm   (description) USING gin
#  index_items_on_product_code_trgm  (product_code) USING gin
#  index_items_on_purchase_id        (purchase_id)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#
require 'rails_helper'

RSpec.describe Item do
  let(:purchase) { create(:purchase) }

  def build_item(**overrides)
    build(:item, { purchase: purchase }.merge(overrides))
  end

  describe 'associations' do
    it 'belongs to a purchase' do
      expect(described_class.reflect_on_association(:purchase).macro).to eq(:belongs_to)
    end

    it 'has many item_categories' do
      expect(described_class.reflect_on_association(:item_categories).macro).to eq(:has_many)
    end

    it 'has many item_logs' do
      expect(described_class.reflect_on_association(:item_logs).macro).to eq(:has_many)
    end
  end

  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build_item).to be_valid
    end

    it 'requires description' do
      i = build_item(description: nil)
      expect(i).not_to be_valid
      expect(i.errors[:description]).to include("can't be blank")
    end

    it 'requires product_code' do
      i = build_item(product_code: nil)
      expect(i).not_to be_valid
      expect(i.errors[:product_code]).to include("can't be blank")
    end

    it 'requires product_url' do
      i = build_item(product_url: nil)
      expect(i).not_to be_valid
      expect(i.errors[:product_url]).to include("can't be blank")
    end

    it 'requires quantity' do
      i = build_item(quantity: nil)
      expect(i).not_to be_valid
      expect(i.errors[:quantity]).to include("can't be blank")
    end

    it 'rejects quantity <= 0' do
      expect(build_item(quantity: 0)).not_to be_valid
      expect(build_item(quantity: -1)).not_to be_valid
    end

    it 'accepts positive decimal quantities' do
      expect(build_item(quantity: BigDecimal('2.5'))).to be_valid
    end

    it 'requires unit_cost' do
      i = build_item(unit_cost: nil)
      expect(i).not_to be_valid
      expect(i.errors[:unit_cost]).to include("can't be blank")
    end

    it 'accepts unit_cost of 0 (free items)' do
      expect(build_item(unit_cost: 0)).to be_valid
    end

    it 'rejects unit_cost < 0' do
      expect(build_item(unit_cost: -1)).not_to be_valid
    end

    it 'requires vat_included to be true or false (not nil)' do
      i = build_item(vat_included: nil)
      expect(i).not_to be_valid
      expect(i.errors[:vat_included]).to include('is not included in the list')
    end
  end

  describe 'custom_category' do
    let(:purchase) { create(:purchase) }

    it 'allows blank' do
      item = build(:item, purchase: purchase, custom_category: nil)
      expect(item).to be_valid
    end

    it 'allows up to 50 characters' do
      item = build(:item, purchase: purchase, custom_category: 'a' * 50)
      expect(item).to be_valid
    end

    it 'rejects values longer than 50 characters' do
      item = build(:item, purchase: purchase, custom_category: 'a' * 51)
      expect(item).not_to be_valid
      expect(item.errors[:custom_category]).to be_present
    end
  end

  describe '#total_cost' do
    it 'returns quantity * unit_cost when VAT is already included' do
      item = build_item(quantity: 2, unit_cost: BigDecimal('68.50'), vat_included: true)
      expect(item.total_cost).to eq(BigDecimal('137.0'))
    end

    it 'multiplies by 1.2 (FIXED_VAT) when VAT is not included' do
      item = build_item(quantity: 1, unit_cost: BigDecimal('100.0'), vat_included: false)
      expect(item.total_cost).to eq(BigDecimal('120.0'))
    end

    it 'uses FIXED_VAT = 1.2' do
      expect(Item::FIXED_VAT).to eq(1.2)
    end
  end

  describe '#link_without_protocol_and_path' do
    it 'returns the hostname for an https URL' do
      item = build_item(product_url: 'https://amazon.co.uk/item/123')
      expect(item.link_without_protocol_and_path).to eq('amazon.co.uk')
    end

    it 'returns the hostname for an http URL' do
      item = build_item(product_url: 'http://rs-online.com/p/abc')
      expect(item.link_without_protocol_and_path).to eq('rs-online.com')
    end
  end

  describe 'scopes' do
    let(:creator) { create(:user) }
    let!(:active_item) { create(:item, purchase: purchase) }
    let!(:discarded_item) do
      create(:item, purchase: purchase).tap do |i|
        i.log_creator_id = creator.id
        i.destroy
      end
    end

    it '.active excludes discarded items' do
      expect(described_class.active).to include(active_item)
      expect(described_class.active).not_to include(discarded_item)
    end

    it '.discarded includes only discarded items' do
      expect(described_class.discarded).to include(discarded_item)
      expect(described_class.discarded).not_to include(active_item)
    end
  end

  describe 'soft-delete' do
    let(:creator) { create(:user) }

    it '#destroy sets discarded_at and does not remove the row' do
      item = create(:item, purchase: purchase)
      item.log_creator_id = creator.id
      expect { item.destroy }.not_to change(described_class.unscoped, :count)
      expect(item.reload.discarded_at).to be_present
    end

    it '#destroy! sets discarded_at and does not remove the row' do
      item = create(:item, purchase: purchase)
      item.log_creator_id = creator.id
      expect { item.destroy! }.not_to change(described_class.unscoped, :count)
      expect(item.reload.discarded_at).to be_present
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists description, product_code, unit_cost, created_at, updated_at' do
      expect(described_class.ransackable_attributes)
        .to match_array(%w[description product_code unit_cost created_at updated_at])
    end
  end

  describe '.ransackable_associations' do
    it 'whitelists item_categories and purchase' do
      expect(described_class.ransackable_associations).to match_array(%w[active_item_categories item_categories purchase])
    end
  end
end
