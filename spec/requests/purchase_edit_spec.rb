# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase editing', type: :request do
  let(:cca)      { create(:cca) }
  let(:budget)   { create(:budget, cca: cca, budget_type: BudgetType::COST_CENTRE) }
  let(:supplier) { create(:supplier, trusted: true) }
  let(:student_role) { TeamRole.find_or_create_by!(role_name: 'Member', role_type: RoleTypeAcademic::STUDENT) }

  let(:student) do
    user = create(:user, user_type: UserType::ACADEMIC)
    AcademicAccess.create!(user: user, cca: cca, team_role: student_role, assigned_by_id: user.id)
    finance_mod = TrainingModule.find_or_create_by!(title: 'Finance') do |m| 
      m.description = 'Test' 
      m.training_type = TrainingType::FINANCE 
    end
    create(:assigned_training, :completed, user: user, training_module: finance_mod)
    user
  end

  let(:other_student) do
    user = create(:user, user_type: UserType::ACADEMIC)
    AcademicAccess.create!(user: user, cca: cca, team_role: student_role, assigned_by_id: user.id)
    finance_mod = TrainingModule.find_or_create_by!(title: 'Finance') do |m| 
      m.description = 'Test' 
      m.training_type = TrainingType::FINANCE 
    end
    create(:assigned_training, :completed, user: user, training_module: finance_mod)
    user
  end

  let(:purchase) do
    p = Purchase.create!(
      brief_description: 'Original description',
      purpose: 'Original purpose',
      cca: cca, requestor: student, budget: budget, supplier: supplier
    )
    p.items.create!(
      description: 'Original item', product_code: 'ORIG-01',
      product_url: 'https://example.com/orig', quantity: 1,
      unit_cost: 50.0, vat_included: true, is_original_purchase: true
    )
    p.submit!(user: student)
    p
  end

  describe 'GET /purchases/:id/edit' do
    it 'lets the requestor edit their own purchase' do
      login_as student, scope: :user
      get edit_purchase_path(purchase)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Edit Purchase Request')
      expect(response.body).to include('Original description')
    end

    it 'blocks another student from editing' do
      login_as other_student, scope: :user
      get edit_purchase_path(purchase)
      expect(response).to redirect_to(root_path)
    end

    it 'blocks editing at terminal stage' do
      purchase.current_step.update!(reviewer_id: student.id, reviewer_action: 'withdraw', comment: 'test')
      login_as student, scope: :user
      get edit_purchase_path(purchase)
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'redirects unauthenticated user to login' do
      get edit_purchase_path(purchase)
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe 'PATCH /purchases/:id' do
    before { login_as student, scope: :user }

    it 'updates the purchase description and purpose' do
      patch purchase_path(purchase), params: {
        purchase: { brief_description: 'Updated description', purpose: 'Updated purpose',
                    budget: budget.id, risk_ass_covered: 'yes', tech_file_needed: 'no',
                    no_of_items: '2' },
        supplier: { selected: "#{supplier.supplier_code} (Trusted)" },
        item_1: { description: 'New item', item_cost: 'NEW-01',
                  item_url: 'https://example.com/new', quantity: '2',
                  unit_cost: '25.0', vat_included: 'yes',
                  category: { Category::ELECTRICAL => '1' } }
      }

      expect(response).to redirect_to(purchase_path(purchase))
      purchase.reload
      expect(purchase.brief_description).to eq('Updated description')
      expect(purchase.purpose).to eq('Updated purpose')
    end

    it 'logs the changes via LogChanges concern' do
      expect {
        patch purchase_path(purchase), params: {
          purchase: { brief_description: 'Changed', purpose: 'Changed purpose',
                      budget: budget.id, risk_ass_covered: 'yes', tech_file_needed: 'no',
                      no_of_items: '1' },
          supplier: { selected: "#{supplier.supplier_code} (Trusted)" },
          item_1: { description: 'Item', item_cost: 'CODE', item_url: 'https://example.com',
                    quantity: '1', unit_cost: '10.0', vat_included: 'yes',
                    category: { Category::ELECTRICAL => '1' } }
        }
      }.to change(PurchaseLog, :count)
    end

    it 'blocks another student from updating' do
      login_as other_student, scope: :user
      patch purchase_path(purchase), params: {
        purchase: { brief_description: 'Hacked', purpose: 'Hacked',
                    budget: budget.id, risk_ass_covered: 'yes', tech_file_needed: 'no' },
        supplier: { selected: "#{supplier.supplier_code} (Trusted)" },
        item_1: { description: 'X', item_cost: 'X', item_url: 'https://x.com',
                  quantity: '1', unit_cost: '1', vat_included: 'yes',
                  category: { Category::ELECTRICAL => '1' } }
      }
      expect(response).to redirect_to(root_path)
      expect(purchase.reload.brief_description).to eq('Original description')
    end

    it 'blocks update at terminal stage' do
      purchase.current_step.update!(reviewer_id: student.id, reviewer_action: 'withdraw', comment: 'test')
      patch purchase_path(purchase), params: {
        purchase: { brief_description: 'Too late', purpose: 'Too late',
                    budget: budget.id, risk_ass_covered: 'yes', tech_file_needed: 'no' },
        supplier: { selected: "#{supplier.supplier_code} (Trusted)" },
        item_1: { description: 'X', item_cost: 'X', item_url: 'https://x.com',
                  quantity: '1', unit_cost: '1', vat_included: 'yes',
                  category: { Category::ELECTRICAL => '1' } }
      }
      expect(response).to redirect_to(purchase_path(purchase))
      expect(purchase.reload.brief_description).to eq('Original description')
    end

    it 'rejects update with blank description' do
      patch purchase_path(purchase), params: {
        purchase: { brief_description: '', purpose: 'Valid',
                    budget: budget.id, risk_ass_covered: 'yes', tech_file_needed: 'no' },
        supplier: { selected: "#{supplier.supplier_code} (Trusted)" },
        item_1: { description: 'Item', item_cost: 'CODE', item_url: 'https://example.com',
                  quantity: '1', unit_cost: '10.0', vat_included: 'yes',
                  category: { Category::ELECTRICAL => '1' } }
      }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'audit trail continuity across edits' do
    let(:item) { purchase.items.first }

    before { login_as student, scope: :user }

    it 'preserves item id and writes one log row per real change' do
      original_id = item.id

      patch purchase_path(purchase), params: {
        purchase: { brief_description: 'Updated description', purpose: purchase.purpose,
                    budget: budget.id, risk_ass_covered: 'yes', tech_file_needed: 'no' },
        supplier: { selected: "#{supplier.supplier_code} (Trusted)" },
        item_1: { id: original_id, description: 'Raspberry Pi 5 16GB', item_cost: item.product_code,
                  item_url: item.product_url, quantity: item.quantity, unit_cost: item.unit_cost,
                  vat_included: 'yes', category: { Category::ELECTRICAL => '1' } }
      }

      expect(response).to redirect_to(purchase_path(purchase))
      expect(purchase.items.active.count).to eq(1)
      expect(purchase.items.active.first.id).to eq(original_id)
      logs = ItemLog.where(item_id: original_id).order(:created_at)
      expect(logs.where(field_changed: 'description').count).to eq(1)
      expect(logs.where(field_changed: 'item_removed').count).to eq(0)
    end
  end
end