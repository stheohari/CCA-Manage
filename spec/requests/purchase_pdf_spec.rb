# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase PDF export', type: :request do
  let(:cca) { create(:cca) }
  let(:budget) do
    admin = create(:user, user_type: UserType::STAFF)
    Budget.create_budget(
      "PDFTEST#{SecureRandom.hex(3)}", BudgetType::COST_CENTRE,
      cca.id, 5000.0, admin.id, 'Test budget'
    )
  end 
  let(:supplier) { create(:supplier, trusted: true) }
  let(:student_role) { TeamRole.find_or_create_by!(role_name: 'Member', role_type: RoleTypeAcademic::STUDENT) }
  let(:safety_reviewer) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:finance_reviewer) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }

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

  let(:approved_purchase) do
    p = Purchase.create!(
      brief_description: 'Lab Equipment', purpose: 'Testing',
      cca: cca, requestor: student, budget: budget, supplier: supplier
    )
    p.items.create!(
      description: 'Oscilloscope', product_code: 'OSC-100',
      product_url: 'https://example.com/osc', quantity: 2,
      unit_cost: 350.0, vat_included: true, is_original_purchase: true
    )
    p.submit!(user: student)
    p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
    p.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
    p
  end

  let(:pending_purchase) do
    p = Purchase.create!(
      brief_description: 'Pending Item', purpose: 'Testing',
      cca: cca, requestor: student, budget: budget, supplier: supplier
    )
    p.items.create!(
      description: 'Resistors', product_code: 'RES-01',
      product_url: 'https://example.com/res', quantity: 100,
      unit_cost: 0.05, vat_included: true, is_original_purchase: true
    )
    p.submit!(user: student)
    p
  end

  before { login_as student, scope: :user }

  it 'downloads a PDF for an approved purchase' do
    get purchase_path(approved_purchase, format: :pdf)
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include('application/pdf')
    expect(response.headers['Content-Disposition']).to include('CCAManage-Purchase-')
    expect(response.headers['Content-Disposition']).to include('.pdf')
  end

  it 'rejects PDF for a purchase still in review' do
    get purchase_path(pending_purchase, format: :pdf)
    expect(response).to redirect_to(purchase_path(pending_purchase))
    expect(flash[:alert]).to include('only available for approved')
  end

  it 'returns HTML by default' do
    get purchase_path(approved_purchase)
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include('text/html')
  end

  it 'includes correct filename in PDF response' do
    get purchase_path(approved_purchase, format: :pdf)
    filename = response.headers['Content-Disposition']
    expect(filename).to include("CCAManage-Purchase-#{approved_purchase.id}-")
    expect(filename).to include(Date.current.to_s)
  end
end
