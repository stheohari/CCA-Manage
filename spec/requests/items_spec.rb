# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Items (Global Purchases)', type: :request do
  let(:user) { create(:user) }
  let(:cca) { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }
  let(:safety_reviewer) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:finance_reviewer) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }

  let(:ordered_purchase) do
    p = Purchase.create!(
      requestor: user, cca: cca, supplier: supplier,
      budget: budget, brief_description: 'Ordered parts', purpose: 'Build'
    )
    p.submit!(user: user)
    p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
    p.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
    p.mark_ordered!(user: safety_reviewer)
    p
  end

  before { login_as(user, scope: :user) }

  describe 'GET /items' do
    it 'returns a successful response' do
      get items_path
      expect(response).to have_http_status(:ok)
    end

    it 'shows items from ordered purchases' do
      Item.create!(
        purchase: ordered_purchase, description: 'Visible Item',
        product_code: 'VIS-1', product_url: 'https://example.com',
        quantity: 1, unit_cost: 50.0, vat_included: true, is_original_purchase: true,
      )
      get items_path
      expect(response.body).to include('Visible Item')
    end

    it 'does not show items from non-ordered purchases' do
      pending_purchase = Purchase.create!(
        requestor: user, cca: cca, supplier: supplier,
        budget: budget, brief_description: 'Pending', purpose: 'Test'
      )
      pending_purchase.submit!(user: user)
      Item.create!(
        purchase: pending_purchase, description: 'Hidden Item',
        product_code: 'HID-1', product_url: 'https://example.com',
        quantity: 1, unit_cost: 10.0, vat_included: true, is_original_purchase: true
      )
      get items_path
      expect(response.body).not_to include('Hidden Item')
    end

    it 'supports search by product code' do
      Item.create!(
        purchase: ordered_purchase, description: 'Raspberry Pi',
        product_code: 'RPI-5', product_url: 'https://example.com',
        quantity: 1, unit_cost: 70.0, vat_included: true, is_original_purchase: true
      )
      get items_path, params: { q: { product_code_or_description_or_purchase_supplier_supplier_name_cont: 'RPI' } }
      expect(response).to have_http_status(:ok)
    end

    it 'supports pagination' do
      get items_path, params: { per_page: 5 }
      expect(response).to have_http_status(:ok)
    end

    it 'redirects when not authenticated' do
      logout :user
      get items_path
      expect(response).to redirect_to(new_user_session_path).or have_http_status(:found)
    end
  end
end
