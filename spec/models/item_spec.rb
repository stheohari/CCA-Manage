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
  let(:purchase) do
    user = create(:user)
    cca = create(:cca)
    supplier = create(:supplier)
    budget = create(:budget, cca: cca)
    Purchase.create!(brief_description: 'Test', purpose: 'Test', cca: cca, requestor: user, budget: budget, supplier: supplier)
  end

  let(:item) do
    Item.create!(purchase: purchase, description: 'Widget', product_code: 'W001', product_url: 'http://example.com', quantity: 2, unit_cost: 10.00, vat_included: true)
  end

  it 'belongs to a purchase' do
    expect(described_class.reflect_on_association(:purchase).macro).to eq(:belongs_to)
  end

  it 'has many item_categories' do
    expect(described_class.reflect_on_association(:item_categories).macro).to eq(:has_many)
  end

  it 'has many item_logs' do
    expect(described_class.reflect_on_association(:item_logs).macro).to eq(:has_many)
  end

  it 'soft deletes with discarded_at' do
    item.destroy
    expect(item.reload.discarded_at).to be_present
  end

  it 'destroy! also soft deletes' do
    item.destroy!
    expect(item.reload.discarded_at).to be_present
  end

  describe 'scopes' do
    it '.active returns non-discarded items' do
      active_item = item
      discarded_item = Item.create!(purchase: purchase, description: 'Old', product_code: 'O001', product_url: 'http://example.com', quantity: 1, unit_cost: 5.00, vat_included: false)
      discarded_item.destroy
      expect(Item.active).to include(active_item)
      expect(Item.active).not_to include(discarded_item)
    end

    it '.discarded returns discarded items' do
      item.destroy
      expect(Item.discarded).to include(item)
    end
  end

  describe '.ransackable_attributes' do
    it 'returns searchable attributes' do
      expect(Item.ransackable_attributes).to include('description', 'product_code', 'unit_cost')
    end
  end

  describe '.ransackable_associations' do
    it 'returns searchable associations' do
      expect(Item.ransackable_associations).to include('item_categories', 'purchase')
    end
  end
end
