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

RSpec.describe Item do
  let(:user) { create(:user) }
  let(:cca) { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }
  let(:purchase) do
    Purchase.create!(
      requestor: user, cca: cca, supplier: supplier,
      budget: budget, brief_description: 'Test', purpose: 'Test'
    )
  end

  let(:item) do
    Item.create!(
      purchase: purchase,
      description: 'Raspberry Pi',
      product_code: 'PI5-8GB',
      product_url: 'https://example.com/pi5',
      quantity: 2,
      unit_cost: 68.50,
      vat_included: true
    )
  end

  describe 'associations' do
    it 'belongs to a purchase' do
      expect(described_class.reflect_on_association(:purchase).macro).to eq(:belongs_to)
    end

    it 'has many item_categories' do
      expect(described_class.reflect_on_association(:item_categories).macro).to eq(:has_many)
    end
  end

  describe 'validations' do
    it 'creates a valid item' do
      expect(item).to be_valid
    end

    it 'requires description' do
      item.description = nil
      expect(item).not_to be_valid
    end

    it 'requires product_code' do
      item.product_code = nil
      expect(item).not_to be_valid
    end

    it 'requires quantity' do
      item.quantity = nil
      expect(item).not_to be_valid
    end

    it 'requires unit_cost' do
      item.unit_cost = nil
      expect(item).not_to be_valid
    end
  end

  describe '#total_cost' do
    it 'calculates quantity times unit cost when VAT included' do
      expect(item.total_cost).to eq(BigDecimal('137.0'))
    end

    it 'calculates with VAT when not included' do
      item_no_vat = Item.create!(
        purchase: purchase,
        description: 'Cable',
        product_code: 'CAB-1',
        product_url: 'https://example.com/cable',
        quantity: 1,
        unit_cost: 100.0,
        vat_included: false
      )
      expect(item_no_vat.total_cost).to eq(BigDecimal('120.0'))
    end
  end

  describe 'scopes' do
    it 'active scope excludes discarded items' do
      item
      discarded_item = Item.create!(
        purchase: purchase,
        description: 'Deleted item',
        product_code: 'DEL-1',
        product_url: 'https://example.com/del',
        quantity: 1,
        unit_cost: 10.0,
        vat_included: true,
        discarded_at: Time.current
      )
      expect(Item.active).to include(item)
      expect(Item.active).not_to include(discarded_item)
    end
  end
end
