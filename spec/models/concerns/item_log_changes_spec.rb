# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ItemLogChanges', type: :model do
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
      purchase: purchase, description: 'Original Item',
      product_code: 'ABC-1', product_url: 'https://example.com',
      quantity: 1, unit_cost: 10.0, vat_included: true, is_original_purchase: true,
    )
  end

  describe 'item field changes' do
    it 'creates a log when description is changed' do
      item.log_creator_id = user.id
      expect {
        item.update!(description: 'Updated Item')
      }.to change(ItemLog, :count).by_at_least(1)

      log = ItemLog.last
      expect(log.field_changed).to eq('description')
      expect(log.old_value).to eq('Original Item')
      expect(log.new_value).to eq('Updated Item')
    end

    it 'creates a log when quantity is changed' do
      item.log_creator_id = user.id
      expect {
        item.update!(quantity: 5)
      }.to change(ItemLog, :count).by_at_least(1)
    end

    it 'creates a log when unit_cost is changed' do
      item.log_creator_id = user.id
      expect {
        item.update!(unit_cost: 25.0)
      }.to change(ItemLog, :count).by_at_least(1)
    end
  end

  describe 'item soft-delete logging' do
    it 'creates a log when item is discarded' do
      item.log_creator_id = user.id
      expect {
        item.update!(discarded_at: Time.current)
      }.to change(ItemLog, :count).by_at_least(1)
    end
  end
end
