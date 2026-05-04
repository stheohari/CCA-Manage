# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase#takeover!', type: :model do
  let(:cca)      { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget)   { create(:budget, cca: cca) }

  let(:student_role) do
    TeamRole.find_or_create_by!(role_name: 'Member', role_type: RoleTypeAcademic::STUDENT)
  end
  let(:finance_officer_role) do
    TeamRole.find_or_create_by!(role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER)
  end

  let(:original_requestor) do
    create(:user, user_type: UserType::ACADEMIC, username: 'alice')
      .tap { |u| AcademicAccess.create!(user: u, cca: cca, team_role: student_role, assigned_by: u) }
  end
  let(:elevated_student) do
    create(:user, user_type: UserType::ACADEMIC, username: 'bob')
      .tap { |u| AcademicAccess.create!(user: u, cca: cca, team_role: finance_officer_role, assigned_by: u) }
  end

  let(:purchase) do
    p = Purchase.create!(
      requestor: original_requestor, cca: cca, supplier: supplier, budget: budget,
      brief_description: 'Drone parts', purpose: 'Project build'
    )
    p.submit!(user: original_requestor)
    p
  end

  describe 'successful takeover' do
    it 'updates requestor_id to the new requestor' do
      purchase.takeover!(new_requestor: elevated_student, comment: 'Original on holiday')
      expect(purchase.reload.requestor_id).to eq(elevated_student.id)
    end

    it 'preserves the displaced requestor in previous_requestor_id' do
      purchase.takeover!(new_requestor: elevated_student, comment: 'Original on holiday')
      expect(purchase.reload.previous_requestor_id).to eq(original_requestor.id)
    end

    it 'returns the displaced requestor id' do
      result = purchase.takeover!(new_requestor: elevated_student, comment: 'Original on holiday')
      expect(result).to eq(original_requestor.id)
    end

    it 'writes a PurchaseLog row with both usernames and the reason' do
      purchase.takeover!(new_requestor: elevated_student, comment: 'Original on holiday')
      log = purchase.purchase_logs.find_by(field_changed: FieldChangedPurchase::REQUESTOR_ID)

      expect(log).to be_present
      expect(log.old_value).to eq('alice')
      expect(log.new_value).to eq('bob')
      expect(log.comment).to eq('Original on holiday')
      expect(log.creator_id).to eq(elevated_student.id)
    end
  end

  describe 'guard clauses' do
    it 'raises when the new requestor is the same as the current requestor' do
      expect {
        purchase.takeover!(new_requestor: original_requestor, comment: 'whatever')
      }.to raise_error(RuntimeError, /your own request/)
    end

    it 'raises when the comment is blank' do
      expect {
        purchase.takeover!(new_requestor: elevated_student, comment: '')
      }.to raise_error(RuntimeError, /reason is required/)
    end

    it 'raises when the purchase is at a non-takeoverable stage' do
      # Drive the purchase to ORDER_PLACED via the workflow so it's terminal.
      safety = create(:user, :safety_team)
      finance = create(:user, :finance_team)
      tech = create(:user, :cca_technician)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance, action: ReviewerAction::APPROVE)
      purchase.mark_ordered!(user: tech)

      expect {
        purchase.takeover!(new_requestor: elevated_student, comment: 'too late')
      }.to raise_error(RuntimeError, /closed or completed/)
    end
  end
end