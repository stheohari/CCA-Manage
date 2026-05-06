# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ItemsHelper, type: :helper do
  describe '#format_categories' do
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
        purchase: purchase, description: 'Part',
        product_code: 'P1', product_url: 'https://example.com',
        quantity: 1, unit_cost: 10.0, vat_included: true, is_original_purchase: true,
      )
    end

    it 'formats a single category' do
      ItemCategory.create!(item: item, category: Category::ELECTRICAL, log_creator_id: user.id)
      result = helper.format_categories(item.item_categories)
      expect(result).to eq('Electrical')
    end

    it 'joins multiple categories with commas' do
      ItemCategory.create!(item: item, category: Category::ELECTRICAL, log_creator_id: user.id)
      ItemCategory.create!(item: item, category: Category::MECHANICAL, log_creator_id: user.id)
      result = helper.format_categories(item.item_categories)
      expect(result).to include('Electrical')
      expect(result).to include('Mechanical')
      expect(result).to include(',')
    end
  end
end
