# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase prioritise (REQ-15A)' do
  let(:cca)      { create(:cca) }
  let(:purchase) { create(:purchase, cca: cca) }
  let(:lead)     { create(:user) }
  let(:pl_role)  { create(:team_role, role_type: RoleTypeAcademic::PROJECT_LEAD, role_name: 'Project Lead') }

  def make_project_lead(user, of_cca)
    AcademicAccess.create!(user: user, cca: of_cca, team_role: pl_role, assigned_by: user)
  end

  context 'as the Project Lead of the CCA' do
    before do
      make_project_lead(lead, cca)
      login_as(lead, scope: :user)
    end

    it 'updates the weighting and redirects back to the purchase' do
      patch prioritise_purchase_path(purchase), params: { priority_weighting: 5 }

      expect(response).to redirect_to(purchase_path(purchase))
      expect(purchase.reload.priority_weighting).to eq(5)
    end

    it 'records the change in the audit trail' do
      expect do
        patch prioritise_purchase_path(purchase), params: { priority_weighting: 4 }
      end.to change { purchase.purchase_logs.where(field_changed: 'priority_weighting').count }.by(1)

      log = purchase.purchase_logs.where(field_changed: 'priority_weighting').last
      expect(log.new_value).to eq('4')
      expect(log.creator_id).to eq(lead.id)
    end

    it 'rejects a weighting below 1 and leaves it unchanged' do
      patch prioritise_purchase_path(purchase), params: { priority_weighting: 0 }

      expect(purchase.reload.priority_weighting).to eq(1)
      expect(flash[:alert]).to be_present
    end

    it 'accepts the maximum weighting of 10' do
      patch prioritise_purchase_path(purchase), params: { priority_weighting: 10 }

      expect(purchase.reload.priority_weighting).to eq(10)
    end

    it 'rejects a weighting above 10 and leaves it unchanged' do
      patch prioritise_purchase_path(purchase), params: { priority_weighting: 11 }

      expect(purchase.reload.priority_weighting).to eq(1)
      expect(flash[:alert]).to be_present
    end
  end

  context 'as a user who is not the Project Lead' do
    before { login_as(create(:user, :finance_coordinator), scope: :user) }

    it 'does not allow changing the weighting' do
      patch prioritise_purchase_path(purchase), params: { priority_weighting: 9 }

      expect(purchase.reload.priority_weighting).to eq(1)
    end
  end

  describe 'sorting the reviewer list by priority' do
    it 'exposes priority_weighting to ransack and sorts descending' do
      expect(Purchase.ransackable_attributes).to include('priority_weighting')

      low  = create(:purchase, priority_weighting: 1)
      high = create(:purchase, priority_weighting: 9)

      sorted = Purchase.ransack(s: 'priority_weighting desc').result.to_a
      expect(sorted.index(high)).to be < sorted.index(low)
    end
  end
end
