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
        target_stage: Stage::MEE_SAFETY_REVIEW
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

    it 'marks as unable to order with reason' do
      patch mark_unable_to_order_purchase_path(purchase), params: { comment: 'Item discontinued' }
      purchase.reload

      expect(purchase.current_stage).to eq(Stage::UNABLE_TO_ORDER)
      expect(response).to redirect_to(purchase_path(purchase))
    end

    it 'rejects without reason' do
      patch mark_unable_to_order_purchase_path(purchase), params: { comment: '' }
      expect(flash[:alert]).to include('reason is required')
    end
  end
end
