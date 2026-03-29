# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchases' do
  let(:user) { create(:user) }
  let(:team_role) { create(:team_role) }
  let(:cca) { create(:cca) }
  let(:budget) { create(:budget, cca: cca) }

  before do
    AcademicAccess.create!(
      user_id: user.id,
      cca_id: cca.id,
      team_role_id: team_role.id,
      assigned_by_id: user.id
    )

    login_as(user, scope: :user)
  end

  describe 'POST /purchases' do
    it 'creates a purchase with one dynamic item for an existing supplier' do
      supplier = create(:supplier, supplier_code: 'SUP-1', trusted: true)

      expect do
        post purchases_path, params: {
          budget: budget.id,
          purpose: 'Order parts for autonomous project',
          supplier: 'SUP-1 (Trusted)',
          description_1: 'Raspberry Pi 5',
          item_cost_1: 'PI5-8GB',
          item_url_1: 'https://example.com/pi5',
          quantity_1: '2',
          unit_cost_1: '68.50',
          total_quantity: '2',
          total_cost: '137.00',
          vat_included_1: 'yes',
          categories_1: Category::SOFTWARE
        }
      end.to change(Purchase, :count).by(1)
                                     .and change(Item, :count).by(1)
                                                              .and change(ItemCategory, :count).by(1)

      expect(response).to redirect_to(new_purchase_path)

      purchase = Purchase.last
      expect(purchase.supplier).to eq(supplier)
      expect(purchase.budget).to eq(budget)
      expect(purchase.cca).to eq(cca)
      expect(purchase.requestor).to eq(user)
      expect(purchase.untrusted_supplier_reason).to be_nil

      created_item = purchase.items.last
      expect(created_item.product_code).to eq('PI5-8GB')
      expect(created_item.vat_included).to be(true)
      expect(created_item.item_categories.pluck(:category)).to contain_exactly(Category::SOFTWARE)
    end

    it 'creates a non-trusted supplier when Other is selected' do
      expect do
        post purchases_path, params: {
          budget: budget.id,
          purpose: 'Order specialist tools',
          supplier: 'Other',
          other_supplier: 'Custom Tools Ltd',
          other_supplier_code: 'CUS-7',
          supplier_reason: 'Only vendor with this specialist item',
          description_1: 'Custom jig',
          item_cost_1: 'JIG-01',
          item_url_1: 'https://example.com/jig',
          quantity_1: '1',
          unit_cost_1: '120.00',
          total_quantity: '1',
          total_cost: '120.00',
          vat_included_1: 'no',
          categories_1: Category::MECHANICAL
        }
      end.to change(Supplier, :count).by(1)
                                     .and change(Purchase, :count).by(1)

      purchase = Purchase.last
      expect(purchase.supplier.supplier_name).to eq('Custom Tools Ltd')
      expect(purchase.supplier.trusted).to be(false)
      expect(purchase.untrusted_supplier_reason).to eq('Only vendor with this specialist item')
    end

    it 'rejects submission when the selected budget is outside the user CCA access' do
      inaccessible_budget = create(:budget)
      supplier = create(:supplier, supplier_code: 'SUP-2')

      expect do
        post purchases_path, params: {
          budget: inaccessible_budget.id,
          purpose: 'Attempted invalid budget request',
          supplier: 'SUP-2 (Trusted)',
          description_1: 'Cable reel',
          item_cost_1: 'CAB-1',
          item_url_1: 'https://example.com/cable',
          quantity_1: '1',
          unit_cost_1: '10.00',
          total_quantity: '1',
          total_cost: '10.00',
          vat_included_1: 'yes',
          categories_1: Category::WIRING
        }
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Selected budget is not available for your account.')
      expect(supplier.reload.purchases).to be_empty
    end

    it 'rejects the purchase when the supplier is Other but no reason is provided' do
      expect do
        post purchases_path, params: {
          budget: budget.id,
          purpose: 'Order from untrusted supplier',
          supplier: 'Other',
          other_supplier: 'Untrusted Vendor Inc',
          other_supplier_code: 'UNTR-9',
          description_1: 'Special component',
          item_cost_1: 'COMP-9',
          item_url_1: 'https://example.com/component',
          quantity_1: '3',
          unit_cost_1: '45.00',
          total_quantity: '3',
          total_cost: '135.00',
          vat_included_1: 'no',
          categories_1: Category::ELECTRICAL
        }
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Reason for using a non-trusted supplier is required.')
    end

    it 'rejects the purchase when the supplier is Other but no other supplier name is provided' do
      expect do
        post purchases_path, params: {
          budget: budget.id,
          purpose: 'Order from untrusted supplier',
          supplier: 'Other',
          other_supplier_code: 'UNTR-9',
          supplier_reason: 'Only vendor for this item',
          description_1: 'Special component',
          item_cost_1: 'COMP-9',
          item_url_1: 'https://example.com/component',
          quantity_1: '3',
          unit_cost_1: '45.00',
          total_quantity: '3',
          total_cost: '135.00',
          vat_included_1: 'no',
          categories_1: Category::ELECTRICAL
        }
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Other supplier name is required.')
    end

    it 'rejects the purchase when the supplier is Other but no other supplier code is provided' do
      expect do
        post purchases_path, params: {
          budget: budget.id,
          purpose: 'Order from untrusted supplier',
          supplier: 'Other',
          other_supplier: 'Untrusted Vendor Inc',
          supplier_reason: 'Only vendor for this item',
          description_1: 'Special component',
          item_cost_1: 'COMP-9',
          item_url_1: 'https://example.com/component',
          quantity_1: '3',
          unit_cost_1: '45.00',
          total_quantity: '3',
          total_cost: '135.00',
          vat_included_1: 'no',
          categories_1: Category::ELECTRICAL
        }
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Other supplier code is required.')
    end
  end

  it 'rejects the purchase when the supplier is not trusted and no reason is provided' do
    create(:supplier, supplier_code: 'OE002', trusted: false)

    expect do
      post purchases_path, params: {
        budget: budget.id,
        purpose: 'Order from untrusted supplier',
        supplier: 'OE002 (Not trusted)',
        description_1: 'Special component',
        item_cost_1: 'COMP-5',
        item_url_1: 'https://example.com/component',
        quantity_1: '2',
        unit_cost_1: '30.00',
        total_quantity: '2',
        total_cost: '60.00',
        vat_included_1: 'no',
        categories_1: Category::ELECTRICAL
      }
    end.not_to change(Purchase, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(flash[:alert]).to include('Reason for using a non-trusted supplier is required.')
  end

  it 'rejects the purchase when items are not covered by risk assessment and no new url provided' do
    create(:supplier, supplier_code: 'SUP-3', trusted: true)

    expect do
      post purchases_path, params: {
        budget: budget.id,
        purpose: 'Order items with insufficient risk assessment',
        risk_ass_covered: 'no',
        supplier: 'SUP-3 (Trusted)',
        description_1: 'High-risk chemical',
        item_cost_1: 'CHEM-1',
        item_url_1: 'https://example.com/chemical',
        quantity_1: '1',
        unit_cost_1: '200.00',
        total_quantity: '1',
        total_cost: '200.00',
        vat_included_1: 'no',
        categories_1: Category::CHEMICAL
      }
    end.not_to change(Purchase, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(flash[:alert]).to include('Risk assessment URL is required for items not covered by CCA risk assessment.')
  end

  it 'rejects the purchase when technical file is required and url is not provided' do
    create(:supplier, supplier_code: 'SUP-3', trusted: true)

    expect do
      post purchases_path, params: {
        budget: budget.id,
        purpose: 'Order items with insufficient risk assessment',
        tech_file_needed: 'yes',
        supplier: 'SUP-3 (Trusted)',
        description_1: 'High-risk chemical',
        item_cost_1: 'CHEM-1',
        item_url_1: 'https://example.com/chemical',
        quantity_1: '1',
        unit_cost_1: '200.00',
        total_quantity: '1',
        total_cost: '200.00',
        vat_included_1: 'no',
        categories_1: Category::CHEMICAL
      }
    end.not_to change(Purchase, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(flash[:alert]).to include('You\'ve indicated a technical file is necessary for items in this request, please provide the file\'s URL in the correct field.')
  end
end
