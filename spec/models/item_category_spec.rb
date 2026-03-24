require 'rails_helper'

RSpec.describe ItemCategory, type: :model do
  let(:user) { create(:user) }

  let(:purchase) do
    cca = create(:cca)
    supplier = create(:supplier)
    budget = create(:budget, cca: cca)
    Purchase.create!(brief_description: 'Test', purpose: 'Test', cca: cca, requestor: user, budget: budget, supplier: supplier)
  end

  let(:item) do
    Item.create!(purchase: purchase, description: 'Widget', product_code: 'W001', product_url: 'http://example.com', quantity: 2, unit_cost: 10.00, vat_included: true)
  end

  it 'belongs to an item' do
    expect(described_class.reflect_on_association(:item).macro).to eq(:belongs_to)
  end

  it 'soft deletes with discarded_at' do
    cat = ItemCategory.new(item: item, category: 'electrical')
    cat.log_creator_id = user.id
    cat.save!
    cat.destroy
    expect(cat.reload.discarded_at).to be_present
  end

  it 'destroy! also soft deletes' do
    cat = ItemCategory.new(item: item, category: 'mechanical')
    cat.log_creator_id = user.id
    cat.save!
    cat.destroy!
    expect(cat.reload.discarded_at).to be_present
  end

  describe 'scopes' do
    it '.active returns non-discarded categories' do
      active = ItemCategory.new(item: item, category: 'electrical')
      active.log_creator_id = user.id
      active.save!
      discarded = ItemCategory.new(item: item, category: 'mechanical')
      discarded.log_creator_id = user.id
      discarded.save!
      discarded.destroy
      expect(ItemCategory.active).to include(active)
      expect(ItemCategory.active).not_to include(discarded)
    end

    it '.discarded returns discarded categories' do
      cat = ItemCategory.new(item: item, category: 'software')
      cat.log_creator_id = user.id
      cat.save!
      cat.destroy
      expect(ItemCategory.discarded).to include(cat)
    end
  end

  describe '.ransackable_attributes' do
    it 'returns searchable attributes' do
      expect(ItemCategory.ransackable_attributes).to include('category')
    end
  end
end
