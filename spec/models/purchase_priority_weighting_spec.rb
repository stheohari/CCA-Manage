# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase priority weighting (REQ-15A)' do
  describe 'default and validation' do
    it 'defaults to 1' do
      expect(Purchase.new.priority_weighting).to eq(1)
    end

    it 'must be an integer of at least 1' do
      purchase = create(:purchase)

      purchase.priority_weighting = 0
      expect(purchase).not_to be_valid
      expect(purchase.errors[:priority_weighting]).to be_present

      purchase.priority_weighting = 3
      purchase.valid?
      expect(purchase.errors[:priority_weighting]).to be_empty
    end
  end

  describe 'audit trail label' do
    it 'knows the priority_weighting field change' do
      expect(FieldChangedPurchase::VALUES).to include('priority_weighting')
      expect(FieldChangedPurchase.humanise('priority_weighting')).to eq('Priority Weighting')
    end
  end

  describe 'User#project_lead_cca_ids' do
    it 'returns only CCAs where the user is a Project Lead' do
      lead       = create(:user)
      led_cca    = create(:cca)
      other_cca  = create(:cca)
      pl_role    = create(:team_role, role_type: RoleTypeAcademic::PROJECT_LEAD, role_name: 'Project Lead')
      member     = create(:team_role)

      AcademicAccess.create!(user: lead, cca: led_cca,   team_role: pl_role, assigned_by: lead)
      AcademicAccess.create!(user: lead, cca: other_cca, team_role: member,  assigned_by: lead)

      expect(lead.project_lead_cca_ids).to contain_exactly(led_cca.id)
    end
  end
end
