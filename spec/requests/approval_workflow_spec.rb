# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Approval Workflow', type: :request do
  let(:team_role) { create(:team_role) }
  let(:cca) { create(:cca) }
  let(:budget) { create(:budget, cca: cca) }
  let(:supplier) { create(:supplier) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }
  let(:finance_module) do
    TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training', training_type: TrainingType::FINANCE)
  end

  let(:safety_reviewer) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:finance_reviewer) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }
  let(:technician) { create(:user, :cca_technician, user_type: UserType::STAFF) }

  let(:purchase) do
    p = Purchase.create!(
      requestor: student, cca: cca, supplier: supplier,
      budget: budget, brief_description: 'Test parts', purpose: 'Project build'
    )
    p.submit!(user: student)
    p
  end

  before do
    AcademicAccess.create!(user: student, cca: cca, team_role: team_role, assigned_by: student)
    AssignedTraining.create!(
      user: student, training_module: finance_module,
      completed_at: Time.current, marker_id: student.id, creator_id: student.id
    )
  end

  # ================================================================
  # Approve
  # ================================================================
  describe 'PATCH /purchases/:id/approve' do
    it 'safety reviewer approves and moves to finance review' do
      login_as(safety_reviewer, scope: :user)
      patch approve_purchase_path(purchase)
      purchase.reload

      expect(purchase.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'finance reviewer approves and moves to order approved' do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
      login_as(finance_reviewer, scope: :user)
      patch approve_purchase_path(purchase)
      purchase.reload

      expect(purchase.current_stage).to eq(Stage::ORDER_APPROVED)
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'rejects unauthorised user' do
      login_as(student, scope: :user)
      patch approve_purchase_path(purchase)
      expect(flash[:alert]).to be_present
    end
  end

  # ================================================================
  # Decline
  # ================================================================
  describe 'PATCH /purchases/:id/decline' do
    before { login_as(safety_reviewer, scope: :user) }

    it 'declines with comment' do
      patch decline_purchase_path(purchase), params: { comment: 'Safety concern' }
      purchase.reload

      expect(purchase.terminal?).to be true
      expect(purchase.declined?).to be true
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'rejects decline without comment' do
      patch decline_purchase_path(purchase), params: { comment: '' }

      expect(flash[:alert]).to include('comment is required')
      expect(purchase.reload.declined?).to be false
    end
  end

  # ================================================================
  # Request More Info
  # ================================================================
  describe 'PATCH /purchases/:id/request_more_info' do
    before { login_as(safety_reviewer, scope: :user) }

    it 'stays at same stage with comment' do
      patch request_more_info_purchase_path(purchase), params: { comment: 'Need supplier quote' }
      purchase.reload

      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
      expect(purchase.current_step).to be_pending
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'rejects without comment' do
      patch request_more_info_purchase_path(purchase), params: { comment: '' }
      expect(flash[:alert]).to include('comment is required')
    end
  end

  # ================================================================
  # Send Back
  # ================================================================
  describe 'PATCH /purchases/:id/send_back' do
    it 'finance reviewer sends back to safety' do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
      login_as(finance_reviewer, scope: :user)

      patch send_back_purchase_path(purchase), params: {
        comment: 'Needs safety re-check',
        dropdown_selection: Stage::MEE_SAFETY_REVIEW
      }
      purchase.reload

      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'rejects without comment' do
      login_as(safety_reviewer, scope: :user)
      patch send_back_purchase_path(purchase), params: { comment: '', target_stage: Stage::REQUESTED }
      expect(flash[:alert]).to include('comment is required')
    end

    it 'rejects without target stage' do
      login_as(safety_reviewer, scope: :user)
      patch send_back_purchase_path(purchase), params: { comment: 'Send back', target_stage: '' }
      expect(flash[:alert]).to include('valid target stage')
    end
  end

  # ================================================================
  # Withdraw
  # ================================================================
  describe 'PATCH /purchases/:id/withdraw' do
    before { login_as(student, scope: :user) }

    it 'withdraws with reason' do
      patch withdraw_purchase_path(purchase), params: { comment: 'No longer needed' }
      purchase.reload

      expect(purchase.withdrawn?).to be true
      expect(response).to redirect_to(root_path)
    end

    it 'rejects without reason' do
      patch withdraw_purchase_path(purchase), params: { comment: '' }
      expect(flash[:alert]).to include('reason is required')
    end
  end

  # ================================================================
  # Mark Ordered
  # ================================================================
  describe 'PATCH /purchases/:id/mark_ordered' do
    before do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
      login_as(technician, scope: :user)
    end

    it 'marks purchase as ordered' do
      patch mark_ordered_purchase_path(purchase)
      purchase.reload

      expect(purchase.current_stage).to eq(Stage::ORDER_PLACED)
      expect(response).to redirect_to(purchase_path(purchase))
    end
  end

  # ================================================================
  # Mark Unable to Order
  # ================================================================
  describe 'PATCH /purchases/:id/mark_unable_to_order' do
    before do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
      login_as(technician, scope: :user)
    end

    it 'marks as unable to order and routes to finance review' do
      patch mark_unable_to_order_purchase_path(purchase), params: { comment: 'Item discontinued' }
      purchase.reload

      expect(purchase.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'rejects without reason' do
      patch mark_unable_to_order_purchase_path(purchase), params: { comment: '' }
      expect(flash[:alert]).to include('reason is required')
    end
  end

  # ================================================================
  # Awaiting student response
  # ================================================================
  describe 'awaiting student response gate' do
    let(:in_more_info_state) do
      purchase.transition_to!(
        next_stage: Stage::MEE_SAFETY_REVIEW,
        reviewer:   safety_reviewer,
        action:     ReviewerAction::REQUEST_MORE_INFO,
        comment:    'Need datasheet'
      )
      purchase
    end

    before { login_as(safety_reviewer, scope: :user) }

    it 'reports awaiting state on the purchase' do
      in_more_info_state
      expect(purchase.reload.awaiting_student_response?).to be true
    end

    it 'blocks approve while awaiting student response' do
      in_more_info_state
      patch approve_purchase_path(purchase)

      expect(response).to redirect_to(purchase_path(purchase))
      follow_redirect!
      expect(flash[:alert]).to match(/awaiting/i)
      expect(purchase.reload.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
      expect(purchase.current_step).to be_pending
    end

    it 'blocks decline while awaiting student response' do
      in_more_info_state
      patch decline_purchase_path(purchase), params: { comment: 'No.' }

      expect(response).to redirect_to(purchase_path(purchase))
      follow_redirect!
      expect(flash[:alert]).to match(/awaiting/i)
      expect(purchase.reload.declined?).to be false
    end

    it 'blocks a second request_more_info while awaiting student response' do
      in_more_info_state
      patch request_more_info_purchase_path(purchase), params: { comment: 'Also need this' }

      expect(response).to redirect_to(purchase_path(purchase))
      follow_redirect!
      expect(flash[:alert]).to match(/awaiting/i)
    end

    it 'blocks send_back while awaiting student response' do
      in_more_info_state
      patch send_back_purchase_path(purchase), params: {
        comment: 'Back to requested', target_stage: Stage::REQUESTED
      }

      expect(response).to redirect_to(purchase_path(purchase))
      follow_redirect!
      expect(flash[:alert]).to match(/awaiting/i)
    end

    it 'allows the student to withdraw while awaiting their response' do
      in_more_info_state
      logout(:user)
      login_as(student, scope: :user)

      patch withdraw_purchase_path(purchase), params: { comment: 'No longer needed' }

      expect(purchase.reload.withdrawn?).to be true
    end

    it 'allows approve after the student has edited' do
      in_more_info_state
      purchase.log_creator_id = student.id
      purchase.update!(brief_description: 'Updated after review')

      expect(purchase.reload.awaiting_student_response?).to be false

      patch approve_purchase_path(purchase)

      expect(purchase.reload.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
    end
  end

  describe 'GET /purchases/pending' do
    let(:safety_reviewer) do
      user = create(:user, user_type: UserType::STAFF)
      StaffAccess.create!(user: user, role: RoleMee::SAFETY_TEAM, assigned_by: user)
      user
    end
    let(:student) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca) { create(:cca, title: 'Robotics Society') }
    let(:supplier) { create(:supplier, supplier_name: 'Acme Components Ltd', supplier_code: 'ACME-1') }
    let(:budget) do
      Budget.create_budget('900900', BudgetType::COST_CENTRE, cca.id, 5000, student.id, nil)
    end
    let(:team_role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end
    let(:pending_purchase) do
      Purchase.create!(
        requestor: student, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'Bearings for chassis', purpose: 'Build season'
      ).tap do |p|
        step = ApprovalStep.create!(purchase: p, stage: Stage::MEE_SAFETY_REVIEW)
        p.update!(approval_step_id: step.id)
        Item.create!(purchase: p, description: 'Ball bearing', product_code: 'BB-1',
                     product_url: 'https://example.com/bb', quantity: 4,
                     unit_cost: 12.50, vat_included: true, is_original_purchase: true)
      end
    end

    before do
      AcademicAccess.create!(user: student, cca: cca, team_role: team_role_student, assigned_by: student)
      pending_purchase
      login_as(safety_reviewer, scope: :user)
    end

    it 'renders a Supplier column header' do
      get pending_purchases_path
      expect(response.body).to match(/<th[^>]*>\s*Supplier\s*</)
    end

    it 'renders a Total Cost column header' do
      get pending_purchases_path
      expect(response.body).to match(/<th[^>]*>\s*Total Cost\s*</)
    end

    it 'shows the supplier name in the row body' do
      get pending_purchases_path
      expect(response.body).to include('Acme Components Ltd')
    end

    it 'shows the total cost in the row body' do
      get pending_purchases_path
      expect(response.body).to include('£50.00')
    end
  end
end
