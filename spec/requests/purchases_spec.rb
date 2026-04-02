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

  def purchase_payload(overrides = {})
    {
      purchase: {
        brief_description: "Vehicle components for autonomous project",
        budget: budget.id,
        purpose: 'Order parts for autonomous project',
        no_of_items: '2',
        total_cost: '137.00'
      },
      supplier: {
        selected: 'SUP-1 (Trusted)'
      },
      item_1: {
        description: 'Raspberry Pi 5',
        item_cost: 'PI5-8GB',
        item_url: 'https://example.com/pi5',
        quantity: '2',
        unit_cost: '68.50',
        vat_included: 'yes',
        category: nested_category_params(Category::SOFTWARE)
      }
    }.deep_merge(overrides)
  end

  def nested_category_params(*categories)
    categories.flatten.each_with_object({}) do |category, params|
      category_value = category.to_s
      params[category_value] = category_value
    end
  end

  describe 'POST /purchases' do
    it 'creates a purchase with one dynamic item for an existing supplier' do
      supplier = create(:supplier, supplier_code: 'SUP-1', trusted: true)

      expect do
        post purchases_path, params: purchase_payload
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
        post purchases_path, params: purchase_payload(
          purchase: {
            purpose: 'Order specialist tools',
            no_of_items: '1',
            total_quantity: '1',
            total_cost: '120.00',
            supplier_reason: 'Only vendor with this specialist item'
          },
          supplier: {
            selected: 'Other',
            other_supplier: 'Custom Tools Ltd',
            other_supplier_code: 'CUS-7'
          },
          item_1: {
            description: 'Custom jig',
            item_cost: 'JIG-01',
            item_url: 'https://example.com/jig',
            quantity: '1',
            unit_cost: '120.00',
            vat_included: 'no',
            category: nested_category_params(Category::MECHANICAL)
          }
        )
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
        post purchases_path, params: purchase_payload(
          purchase: {
            budget: inaccessible_budget.id,
            purpose: 'Attempted invalid budget request',
            no_of_items: '1',
            total_quantity: '1',
            total_cost: '10.00'
          },
          supplier: {
            selected: 'SUP-2 (Trusted)'
          },
          item_1: {
            description: 'Cable reel',
            item_cost: 'CAB-1',
            item_url: 'https://example.com/cable',
            quantity: '1',
            unit_cost: '10.00',
            vat_included: 'yes',
            category: nested_category_params(Category::WIRING)
          }
        )
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Selected budget is not available for your account.')
      expect(supplier.reload.purchases).to be_empty
    end

    it 'rejects the purchase when the supplier is Other but no reason is provided' do
      expect do
        post purchases_path, params: purchase_payload(
          purchase: {
            purpose: 'Order from untrusted supplier',
            no_of_items: '3',
            total_quantity: '3',
            total_cost: '135.00'
          },
          supplier: {
            selected: 'Other',
            other_supplier: 'Untrusted Vendor Inc',
            other_supplier_code: 'UNTR-9'
          },
          item_1: {
            description: 'Special component',
            item_cost: 'COMP-9',
            item_url: 'https://example.com/component',
            quantity: '3',
            unit_cost: '45.00',
            vat_included: 'no',
            category: nested_category_params(Category::ELECTRICAL)
          }
        )
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Reason for using a non-trusted supplier is required.')
    end

    it 'rejects the purchase when the supplier is Other but no other supplier name is provided' do
      expect do
        post purchases_path, params: purchase_payload(
          purchase: {
            purpose: 'Order from untrusted supplier',
            no_of_items: '3',
            total_quantity: '3',
            total_cost: '135.00',
            supplier_reason: 'Only vendor for this item'
          },
          supplier: {
            selected: 'Other',
            other_supplier_code: 'UNTR-9'
          },
          item_1: {
            description: 'Special component',
            item_cost: 'COMP-9',
            item_url: 'https://example.com/component',
            quantity: '3',
            unit_cost: '45.00',
            vat_included: 'no',
            category: nested_category_params(Category::ELECTRICAL, Category::MECHANICAL)
          }
        )
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Other supplier name is required.')
    end

    it 'rejects the purchase when the supplier is Other but no other supplier code is provided' do
      expect do
        post purchases_path, params: purchase_payload(
          purchase: {
            purpose: 'Order from untrusted supplier',
            no_of_items: '3',
            total_quantity: '3',
            total_cost: '135.00',
            supplier_reason: 'Only vendor for this item'
          },
          supplier: {
            selected: 'Other',
            other_supplier: 'Untrusted Vendor Inc'
          },
          item_1: {
            description: 'Special component',
            item_cost: 'COMP-9',
            item_url: 'https://example.com/component',
            quantity: '3',
            unit_cost: '45.00',
            vat_included: 'no',
            category: nested_category_params(Category::ELECTRICAL)
          }
        )
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Other supplier code is required.')
    end

    it 'rejects the purchase when the supplier is not trusted and no reason is provided' do
      create(:supplier, supplier_code: 'OE002', trusted: false)

      expect do
        post purchases_path, params: purchase_payload(
          purchase: {
            purpose: 'Order from untrusted supplier',
            no_of_items: '2',
            total_quantity: '2',
            total_cost: '60.00'
          },
          supplier: {
            selected: 'OE002 (Not trusted)'
          },
          item_1: {
            description: 'Special component',
            item_cost: 'COMP-5',
            item_url: 'https://example.com/component',
            quantity: '2',
            unit_cost: '30.00',
            vat_included: 'no',
            category: nested_category_params(Category::ELECTRICAL)
          }
        )
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Reason for using a non-trusted supplier is required.')
    end

    it 'rejects the purchase when items are not covered by risk assessment and no new url provided' do
      create(:supplier, supplier_code: 'SUP-3', trusted: true)

      expect do
        post purchases_path, params: purchase_payload(
          purchase: {
            purpose: 'Order items with insufficient risk assessment',
            no_of_items: '1',
            total_quantity: '1',
            total_cost: '200.00',
            risk_ass_covered: 'no'
          },
          supplier: {
            selected: 'SUP-3 (Trusted)'
          },
          item_1: {
            description: 'High-risk chemical',
            item_cost: 'CHEM-1',
            item_url: 'https://example.com/chemical',
            quantity: '1',
            unit_cost: '200.00',
            vat_included: 'no',
            category: nested_category_params(Category::CHEMICAL)
          }
        )
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('Risk assessment URL is required for items not covered by CCA risk assessment.')
    end

    it 'rejects the purchase when technical file is required and url is not provided' do
      create(:supplier, supplier_code: 'SUP-3', trusted: true)

      expect do
        post purchases_path, params: purchase_payload(
          purchase: {
            purpose: 'Order items with insufficient risk assessment',
            no_of_items: '1',
            total_quantity: '1',
            total_cost: '200.00',
            tech_file_needed: 'yes'
          },
          supplier: {
            selected: 'SUP-3 (Trusted)'
          },
          item_1: {
            description: 'High-risk chemical',
            item_cost: 'CHEM-1',
            item_url: 'https://example.com/chemical',
            quantity: '1',
            unit_cost: '200.00',
            vat_included: 'no',
            category: nested_category_params(Category::CHEMICAL)
          }
        )
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to include('You\'ve indicated a technical file is necessary for items in this request, please provide the file\'s URL in the correct field.')
    end
  end
end
