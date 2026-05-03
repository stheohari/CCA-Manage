# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase escalation', type: :model do
  let(:cca)       { create(:cca) }
  let(:supplier)  { create(:supplier) }
  let(:budget)    { create(:budget, cca: cca) }
  let(:requestor) { create(:user, user_type: UserType::ACADEMIC) }
  let(:reviewer)  { create(:user, :safety_team) }

  let(:purchase) do
    p = Purchase.create!(
      requestor: requestor, cca: cca, supplier: supplier, budget: budget,
      brief_description: 'Test', purpose: 'testing'
    )
    p.submit!(user: requestor)
    p
  end

  describe '#escalate!' do
    it 'sets escalated_at, escalated_by, and escalation_reason' do
      purchase.escalate!(escalator: reviewer, comment: 'Need help')
      purchase.reload
      expect(purchase.escalated_at).to be_present
      expect(purchase.escalated_by).to eq(reviewer)
      expect(purchase.escalation_reason).to eq('Need help')
    end

    it 'flips escalated? to true' do
      expect { purchase.escalate!(escalator: reviewer, comment: 'go') }
        .to change { purchase.reload.escalated? }.from(false).to(true)
    end

    it 'raises on blank comment' do
      expect { purchase.escalate!(escalator: reviewer, comment: '') }
        .to raise_error(RuntimeError, /reason is required/)
    end

    it 'raises on re-escalation' do
      purchase.escalate!(escalator: reviewer, comment: 'first')
      expect { purchase.escalate!(escalator: reviewer, comment: 'second') }
        .to raise_error(RuntimeError, /already been escalated/)
    end
  end

  describe '#escalation_recipients' do
    let(:lead_role)    { TeamRole.find_or_create_by!(role_type: RoleTypeAcademic::ACADEMIC_LEAD, role_name: 'Academic Lead') }
    let(:student_role) { TeamRole.find_or_create_by!(role_type: RoleTypeAcademic::STUDENT, role_name: 'Member') }
    let(:lead1)        { create(:user, user_type: UserType::ACADEMIC) }
    let(:lead2)        { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: lead1,     cca: cca, team_role: lead_role,    assigned_by: lead1)
      AcademicAccess.create!(user: lead2,     cca: cca, team_role: lead_role,    assigned_by: lead2)
      AcademicAccess.create!(user: requestor, cca: cca, team_role: student_role, assigned_by: requestor)
    end

    it 'returns Academic Leads plus the requestor' do
      expect(purchase.escalation_recipients).to match_array([lead1, lead2, requestor])
    end

    it 'excludes the supplied user' do
      expect(purchase.escalation_recipients(excluding: lead1)).not_to include(lead1)
      expect(purchase.escalation_recipients(excluding: lead1)).to include(lead2, requestor)
    end

    it 'returns empty when nobody is left after exclusion' do
      bare_cca = create(:cca)
      bare_purchase = Purchase.create!(
        requestor: requestor, cca: bare_cca, supplier: supplier,
        budget: create(:budget, cca: bare_cca),
        brief_description: 'Bare', purpose: 'test'
      )
      expect(bare_purchase.escalation_recipients(excluding: requestor)).to be_empty
    end

    it 'includes the previous requestor when set' do
      former = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: former, cca: cca, team_role: student_role, assigned_by: former)
      purchase.update!(previous_requestor_id: former.id)

      expect(purchase.escalation_recipients).to include(former)
    end

    it 'omits the previous requestor when none is set' do
      expect(purchase.previous_requestor).to be_nil
      expect(purchase.escalation_recipients).not_to include(nil)
    end
  end
end
