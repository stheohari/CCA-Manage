# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase takeover', type: :request do
  let(:cca)      { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget)   { create(:budget, cca: cca) }
  let(:other_cca) { create(:cca) }

  let(:student_role) do
    TeamRole.find_or_create_by!(role_name: 'Member', role_type: RoleTypeAcademic::STUDENT)
  end
  let(:finance_officer_role) do
    TeamRole.find_or_create_by!(role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER)
  end
  let(:finance_module) do
    TrainingModule.find_or_create_by!(training_type: TrainingType::FINANCE) do |m|
      m.title = 'Finance'
      m.description = 'Finance training module'
    end
  end

  def with_finance_training(user)
    AssignedTraining.create!(
      user: user, training_module: finance_module,
      completed_at: Time.current, marker: user, creator: user
    )
    user
  end

  let(:original_requestor) do
    user = create(:user, user_type: UserType::ACADEMIC, username: 'alice')
    AcademicAccess.create!(user: user, cca: cca, team_role: student_role, assigned_by: user)
    with_finance_training(user)
  end

  let(:elevated_student) do
    user = create(:user, user_type: UserType::ACADEMIC, username: 'bob')
    AcademicAccess.create!(user: user, cca: cca, team_role: finance_officer_role, assigned_by: user)
    with_finance_training(user)
  end

  let(:plain_student_same_cca) do
    user = create(:user, user_type: UserType::ACADEMIC, username: 'carol')
    AcademicAccess.create!(user: user, cca: cca, team_role: student_role, assigned_by: user)
    with_finance_training(user)
  end

  let(:purchase) do
    p = Purchase.create!(
      requestor: original_requestor, cca: cca, supplier: supplier, budget: budget,
      brief_description: 'Drone parts', purpose: 'Project build'
    )
    p.submit!(user: original_requestor)
    p
  end

  describe 'PATCH /purchases/:id/takeover' do
    it 'happy path: elevated student in same CCA can take over with a reason' do
      login_as(elevated_student, scope: :user)
      patch takeover_purchase_path(purchase), params: { comment: 'Original on holiday' }

      expect(response).to redirect_to(purchase_path(purchase))
      expect(flash[:notice]).to match(/taken over/)
      expect(purchase.reload.requestor_id).to eq(elevated_student.id)
      expect(purchase.reload.previous_requestor_id).to eq(original_requestor.id)
    end

    it 'creates a notification for the displaced requestor' do
      login_as(elevated_student, scope: :user)

      expect {
        patch takeover_purchase_path(purchase), params: { comment: 'Original on holiday' }
      }.to change { UserNotification.where(receiver_id: original_requestor.id).count }.by(1)

      notification = original_requestor.user_notifications.last.notification
      expect(notification.title).to eq('Purchase request taken over')
      expect(notification.message).to include('bob' )  # full_name happens to start with username here
      expect(notification.message).to include('Original on holiday')
    end

    it 'rejects a takeover with a blank comment' do
      login_as(elevated_student, scope: :user)
      patch takeover_purchase_path(purchase), params: { comment: '   ' }

      expect(response).to redirect_to(purchase_path(purchase))
      expect(flash[:alert]).to match(/reason is required/)
      expect(purchase.reload.requestor_id).to eq(original_requestor.id)
    end

    it 'denies a plain student without an elevated role' do
      login_as(plain_student_same_cca, scope: :user)
      patch takeover_purchase_path(purchase), params: { comment: 'I want this' }

      # CanCan::AccessDenied is rescued in ApplicationController and redirects to root.
      expect(response).to redirect_to(root_path)
      expect(purchase.reload.requestor_id).to eq(original_requestor.id)
    end

    it 'rejects an attempt by the original requestor to take over their own request' do
      # original_requestor would also need to be elevated for the ability check
      # to pass; promote them first so we exercise the model-level guard.
      original_requestor.academic_accesses.first.update!(team_role: finance_officer_role)

      login_as(original_requestor, scope: :user)
      patch takeover_purchase_path(purchase), params: { comment: 'me me me' }

      expect(response).to redirect_to(purchase_path(purchase))
      expect(flash[:alert]).to match(/your own request/)
    end

    it 'rejects a takeover of an already-ordered purchase' do
      safety = create(:user, :safety_team)
      finance = create(:user, :finance_team)
      tech = create(:user, :cca_technician)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance, action: ReviewerAction::APPROVE)
      purchase.mark_ordered!(user: tech)

      login_as(elevated_student, scope: :user)
      patch takeover_purchase_path(purchase), params: { comment: 'too late' }

      expect(response).to redirect_to(purchase_path(purchase))
      expect(flash[:alert]).to match(/closed or completed/)
      expect(purchase.reload.requestor_id).not_to eq(elevated_student.id)
    end
  end
end