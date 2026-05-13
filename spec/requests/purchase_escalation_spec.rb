# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase escalation', type: :request do
  include ActiveJob::TestHelper

  let(:cca)      { create(:cca, title: 'Computer Science') }
  let(:supplier) { create(:supplier) }
  let(:budget)   { create(:budget, cca: cca) }

  let(:lead_role)    { TeamRole.find_or_create_by!(role_type: RoleTypeAcademic::ACADEMIC_LEAD, role_name: 'Academic Lead') }
  let(:student_role) { TeamRole.find_or_create_by!(role_type: RoleTypeAcademic::STUDENT, role_name: 'Member') }

  let(:requestor)        { create(:user, user_type: UserType::ACADEMIC) }
  let(:academic_lead)    { create(:user, user_type: UserType::ACADEMIC) }
  let(:safety_reviewer)  { create(:user, :safety_team) }
  let(:finance_reviewer) { create(:user, :finance_team) }

  before do
    AcademicAccess.create!(user: requestor,     cca: cca, team_role: student_role, assigned_by: requestor)
    AcademicAccess.create!(user: academic_lead, cca: cca, team_role: lead_role,    assigned_by: academic_lead)
  end

  let(:purchase) do
    p = Purchase.create!(
      requestor: requestor, cca: cca, supplier: supplier, budget: budget,
      brief_description: 'Test escalation', purpose: 'testing'
    )
    p.submit!(user: requestor)
    p
  end

  describe 'PATCH /purchases/:id/escalate' do
    it 'happy path: escalates and queues an email' do
      login_as(safety_reviewer, scope: :user)

      perform_enqueued_jobs do
        patch escalate_purchase_path(purchase), params: { comment: 'Need second opinion' }
      end

      expect(response).to redirect_to(purchase_path(purchase))
      expect(flash[:notice]).to match(/escalated/i)

      purchase.reload
      expect(purchase).to be_escalated
      expect(purchase.escalated_by).to eq(safety_reviewer)
      expect(purchase.escalation_reason).to eq('Need second opinion')

      mail = ActionMailer::Base.deliveries.last
      expect(mail).to be_present
      expect(mail.subject).to match(/escalated/i)
      expect(mail.bcc).to include(academic_lead.email)
    end

    it 'rejects a blank reason' do
      login_as(safety_reviewer, scope: :user)
      patch escalate_purchase_path(purchase), params: { comment: '   ' }

      expect(flash[:alert]).to match(/reason is required/i)
      expect(purchase.reload).not_to be_escalated
    end

    it 'rejects re-escalation' do
      purchase.escalate!(escalator: safety_reviewer, comment: 'first')

      login_as(safety_reviewer, scope: :user)
      patch escalate_purchase_path(purchase), params: { comment: 'second' }

      expect(flash[:alert]).to match(/already been escalated/i)
    end

    it 'rejects when no recipients are available' do
      academic_lead.academic_accesses.active.each(&:destroy!)

      login_as(safety_reviewer, scope: :user)
      patch escalate_purchase_path(purchase), params: { comment: 'go' }

      expect(flash[:alert]).to match(/no recipients|Academic Lead/i)
      expect(purchase.reload).not_to be_escalated
    end

    it 'denies a plain student' do
      login_as(requestor, scope: :user)
      patch escalate_purchase_path(purchase), params: { comment: 'go' }

      expect(response).to redirect_to(root_path)
      expect(purchase.reload).not_to be_escalated
    end

    it 'denies a finance reviewer when the purchase is at safety stage' do
      login_as(finance_reviewer, scope: :user)
      patch escalate_purchase_path(purchase), params: { comment: 'go' }

      expect(response).to redirect_to(root_path)
      expect(purchase.reload).not_to be_escalated
    end
  end
end
