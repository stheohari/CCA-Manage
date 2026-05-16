# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchases' do
  let(:user) { create(:user) }
  let(:team_role) { create(:team_role) }
  let(:cca) { create(:cca) }
  let(:budget) { create(:budget, cca: cca) }
  let(:finance_module) do
    TrainingModule.find_or_create_by!(
      title: 'Finance',
      training_type: TrainingType::FINANCE,
      description: 'Finance training'
    )
  end

  before do
    AcademicAccess.create!(
      user_id: user.id,
      cca_id: cca.id,
      team_role_id: team_role.id,
      assigned_by_id: user.id
    )

    AssignedTraining.create!(
      user: user,
      training_module: finance_module,
      creator: user,
      marker: user,
      completed_at: Time.current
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

      expect(response).to redirect_to('/')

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
            category: nested_category_params(Category::MECHANICAL),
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

    it 're-renders the budget dropdown after a validation error' do
      post purchases_path, params: purchase_payload(
        purchase: { brief_description: '' }   # force an error
      )

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(budget.cost_code)
    end

    it 'rejects the request when the student has no finance training' do
      user.assigned_trainings.active.find_each(&:destroy!)
      user.reload

      expect do
        post purchases_path, params: purchase_payload
      end.not_to change(Purchase, :count)

      expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
    end
  end

  describe 'POST /purchases with a custom category' do
    let!(:supplier) { create(:supplier, supplier_code: 'SUP-1', trusted: true) }

    it 'persists custom categories alongside predefined ones' do
      post purchases_path, params: purchase_payload(
        purchase: { no_of_items: '2', total_cost: '137.00' },
        item_1: {
          description: 'Raspberry Pi 5',
          item_cost: 'PI5-8GB',
          item_url: 'https://example.com/pi5',
          quantity: '2',
          unit_cost: '68.50',
          vat_included: 'yes',
          custom_categories: ['3D printed parts'],
          category: nested_category_params(Category::MECHANICAL)
        }
      )

      created = Purchase.last.items.first
      expect(created.item_categories.predefined.pluck(:category)).to include(Category::MECHANICAL)
      expect(created.item_categories.custom.pluck(:category)).to eq(['3D printed parts'])
    end

    it 'accepts multiple custom categories on one item' do
      post purchases_path, params: purchase_payload(
        purchase: { no_of_items: '2', total_cost: '137.00' },
        item_1: {
          description: 'Raspberry Pi 5',
          item_cost: 'PI5-8GB',
          item_url: 'https://example.com/pi5',
          quantity: '2',
          unit_cost: '68.50',
          vat_included: 'yes',
          custom_categories: ['3D printed parts', 'Hand soldered'],
          category: nested_category_params(Category::MECHANICAL)
        }
      )

      custom = Purchase.last.items.first.item_categories.custom.pluck(:category)
      expect(custom).to match_array(['3D printed parts', 'Hand soldered'])
    end

    it 'accepts a custom category alone with no predefined categories' do
      payload = purchase_payload(
        purchase: { no_of_items: '1', total_cost: '5.00' },
        item_1: {
          description: 'Bespoke item',
          item_cost: 'BESPOKE-1',
          item_url: 'https://example.com/x',
          quantity: '1',
          unit_cost: '5.00',
          vat_included: 'yes',
          custom_categories: ['Made in-house']
        }
      )
      payload[:item_1].delete(:category)

      post purchases_path, params: payload

      item = Purchase.last.items.first
      expect(item.item_categories.predefined).to be_empty
      expect(item.item_categories.custom.pluck(:category)).to eq(['Made in-house'])
    end
  end

  describe 'GET /purchases' do
    it 'is not a recognised route' do
      resolved = Rails.application.routes.recognize_path('/purchases', method: :get)
      expect(resolved[:controller]).not_to eq('purchases')
    end
  end

  describe 'GET /purchases/new short-circuits when unauthorised' do
    let(:no_cca_user) { create(:user, user_type: UserType::ACADEMIC) }

    before { login_as(no_cca_user, scope: :user) }

    it 'redirects to root with an alert and does not raise' do
      expect { get new_purchase_path }.not_to raise_error
      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to be_present
    end
  end

  describe 'GET /purchases/:id risk-assessment fallback' do
    let(:owner) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca_with_ra) do
      create(:cca, risk_assessment_url: 'https://drive.google.com/file/d/CCA-RA-2026/view')
    end
    let(:supplier) { create(:supplier) }
    let(:budget_for_cca) do
      Budget.create_budget('500500', BudgetType::COST_CENTRE, cca_with_ra.id, 1000, owner.id, nil)
    end
    let(:team_role_student_local) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end
    let(:purchase_covered_by_cca_ra) do
      Purchase.create!(
        requestor: owner, cca: cca_with_ra, supplier: supplier,
        budget: budget_for_cca, brief_description: 'Covered',
        purpose: 'Testing fallback', risk_assessment_url: nil
      ).tap do |p|
        ApprovalStep.create!(purchase: p, stage: Stage::REQUESTED)
        Item.create!(purchase: p, description: 'Cable', product_code: 'C1',
                     product_url: 'https://example.com/cable', quantity: 1,
                     unit_cost: 5, vat_included: true, is_original_purchase: true)
      end
    end

    before do
      AcademicAccess.create!(user: owner, cca: cca_with_ra,
                             team_role: team_role_student_local,
                             assigned_by: owner)
      login_as(owner, scope: :user)
    end

    it 'renders the CCA risk-assessment URL when the purchase has none of its own' do
      get purchase_path(purchase_covered_by_cca_ra)
      expect(response.body).to include(cca_with_ra.risk_assessment_url)
    end

    it 'does not render the "No supporting documents attached" message when the CCA RA covers it' do
      get purchase_path(purchase_covered_by_cca_ra)
      expect(response.body).not_to include('No supporting documents attached')
    end
  end

  describe 'budget dropdown on /purchases/new' do
    let(:owner) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca_a) { create(:cca, title: 'Robotics') }
    let(:cca_b) { create(:cca, title: 'Formula Student') }
    let(:team_role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training',
                                        training_type: TrainingType::FINANCE)
    end

    before do
      AcademicAccess.create!(user: owner, cca: cca_a, team_role: team_role_student, assigned_by: owner)
      AcademicAccess.create!(user: owner, cca: cca_b, team_role: team_role_student, assigned_by: owner)
      AssignedTraining.create!(user: owner, training_module: finance_module,
                               completed_at: Time.current, creator: owner, marker: owner)
      Budget.create_budget('100100', BudgetType::COST_CENTRE, cca_a.id, 1000, owner.id, 'Travel only')
      Budget.create_budget('200200', BudgetType::COST_CENTRE, cca_b.id, 2000, owner.id, nil)
      login_as(owner, scope: :user)
    end

    it 'lists budgets from the session-selected CCA, not just ccas.first' do
      session_cca_id = cca_b.id
      get root_path
      patch current_cca_path, params: { cca_id: session_cca_id }
      get new_purchase_path
      expect(response.body).to include('200200')
      expect(response.body).not_to include('100100')
    end

    it 'shows the spending restriction text when budget.purpose is present' do
      get new_purchase_path
      expect(response.body).to include('Travel only')
    end

    it 'shows the current budget value, not 0' do
      get new_purchase_path
      expect(response.body).to include('£1,000.00').or include('£1000')
    end
  end

  describe 'supplier trusted flag derived server-side' do
    let(:owner) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca) { create(:cca) }
    let(:team_role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end
    let!(:untrusted_supplier) do
      create(:supplier, supplier_name: 'Sketchy Supplies', supplier_code: 'SK-1', trusted: false)
    end
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training',
                                        training_type: TrainingType::FINANCE)
    end

    before do
      AcademicAccess.create!(user: owner, cca: cca, team_role: team_role_student, assigned_by: owner)
      AssignedTraining.create!(user: owner, training_module: finance_module,
                               completed_at: Time.current, creator: owner, marker: owner)
      login_as(owner, scope: :user)
    end

    it 'reveals the supplier_reason field when the typed supplier is non-trusted, even if the label string is changed' do
      post purchases_path, params: { supplier: { selected: 'SK-1 (Whatever Label Format)' } }
      expect(response.body).to match(/id=["']reason["'][^>]*style=["'][^"']*display:\s*flex/)
    end
  end
end
