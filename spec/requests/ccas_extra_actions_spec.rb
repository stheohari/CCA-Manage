# frozen_string_literal: true

require 'rails_helper'

# Extra coverage for CcasController focused on the actions that the main
# ccas_spec does not exercise: #destroy (the cleanup transaction) and
# #import_ccas (the upload guard paths).

RSpec.describe 'CCAs extra actions' do
  describe 'DELETE /ccas/:id' do
    let(:admin)   { create(:user, :system_admin, user_type: UserType::STAFF) }
    let(:student) { create(:user, :student, user_type: UserType::ACADEMIC) }
    let(:cca)     { create(:cca) }
    let(:supplier) { create(:supplier) }
    let(:role) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end

    context 'as a system admin' do
      before { login_as(admin, scope: :user) }
      after  { logout(:user) }

      it 'soft deletes the CCA, its budgets, revokes accesses, and withdraws open purchases' do
        budget = create(:budget, cca: cca)
        access = AcademicAccess.create!(user: student, cca: cca, team_role: role, assigned_by: admin)
        open_purchase = Purchase.create!(
          requestor: student, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Open request', purpose: 'testing'
        )
        open_purchase.submit!(user: student)

        delete cca_path(cca)

        expect(response).to redirect_to(ccas_path)
        expect(cca.reload.discarded_at).to be_present
        expect(budget.reload.discarded_at).to be_present
        expect(access.reload.revoked_at).to be_present
        expect(open_purchase.reload.withdrawn?).to be true
      end
    end

    context 'as a plain student' do
      before { login_as(student, scope: :user) }
      after  { logout(:user) }

      it 'is denied and does not soft delete the CCA' do
        delete cca_path(cca)
        expect(cca.reload.discarded_at).to be_nil
        expect(response).to be_redirect.or have_http_status(:forbidden)
      end
    end
  end

  describe 'POST /ccas/import_ccas guard paths' do
    let(:admin) { create(:user, :system_admin, user_type: UserType::STAFF) }
    before { login_as(admin, scope: :user) }
    after  { logout(:user) }

    it 'redirects with the must-select-file alert when no upload is provided' do
      post import_ccas_ccas_path
      expect(response).to have_http_status(:see_other)
      expect(flash[:alert]).to eq(I18n.t('upload.must-select-file'))
    end
  end
end
