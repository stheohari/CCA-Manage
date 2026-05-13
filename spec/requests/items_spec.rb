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

  describe 'GET /items eager-loads active_item_categories' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca) { create(:cca) }
    let(:supplier) { create(:supplier) }
    let(:budget) do
      Budget.create_budget('900900', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
    end
    let(:team_role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)
      login_as(user, scope: :user)

      purchase = Purchase.create!(
        requestor: user, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'For items test', purpose: 'test'
      )
      ApprovalStep.create!(purchase: purchase, stage: Stage::ORDER_PLACED)
      5.times do |i|
        item = Item.create!(purchase: purchase, description: "Item #{i}", product_code: "IT-#{i}",
                            product_url: 'https://example.com', quantity: 1,
                            unit_cost: 10, vat_included: true, is_original_purchase: true)
        ItemCategory.create!(item: item, category: Category::VALUES.first, is_original_purchase: true)
      end
    end

    it 'renders item categories without exploding the query count' do
      query_count = 0
      counter = lambda do |_n, _s, _f, _i, payload|
        query_count += 1 unless payload[:name].in?(['SCHEMA', 'TRANSACTION'])
      end
      ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') do
        get items_path
      end

      expect(response).to have_http_status(:ok)
      expect(query_count).to be < 60
    end
  end
end
