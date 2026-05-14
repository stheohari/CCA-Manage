# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Manage CCAs', type: :request do
  let(:admin) { create(:user, :system_admin) }
  let(:academic) { create(:user, user_type: UserType::ACADEMIC) }
  let(:default_manage_ccas_path) { manage_ccas_path(tab: 'create', per_page: 10) }

  describe 'GET /manage_ccas' do
    context 'as system admin' do
      before { login_as(admin, scope: :user) }

      it 'returns success' do
        get default_manage_ccas_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'as a non-admin academic' do
      before { login_as(academic, scope: :user) }

      it 'redirects to root with an alert' do
        get default_manage_ccas_path
        expect(response).to redirect_to(root_path)
        follow_redirect!
        expect(flash[:alert]).to be_present
      end
    end

    context 'when not logged in' do
      it 'redirects to the sign-in page' do
        get default_manage_ccas_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe 'POST /manage_ccas/bulk_update (F-018 cross-CCA scoping)' do
    let(:cca)       { create(:cca, title: 'Target CCA') }
    let(:other_cca) { create(:cca, title: 'Other CCA') }
    let(:victim)    { create(:user, user_type: UserType::ACADEMIC) }
    let(:team_role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end
    let(:other_role) do
      TeamRole.find_or_create_by!(role_name: 'Project Lead', role_type: RoleTypeAcademic::PROJECT_LEAD)
    end
    let!(:other_cca_access) do
      AcademicAccess.create!(user: victim, cca: other_cca,
                             team_role: team_role_student, assigned_by: admin)
    end

    before { login_as(admin, scope: :user) }

    it 'does not revoke an access id submitted from a different CCA' do
      post bulk_update_manage_ccas_path, params: {
        cca_id:             cca.id,
        remove_access_ids:  [other_cca_access.id]
      }

      expect(other_cca_access.reload.revoked_at).to be_nil
    end

    it 'does not change the team role of an access id submitted from a different CCA' do
      original_role_id = other_cca_access.team_role_id

      post bulk_update_manage_ccas_path, params: {
        cca_id:       cca.id,
        role_updates: {
          other_cca_access.id.to_s => { 'role_id' => other_role.id.to_s }
        }
      }

      expect(other_cca_access.reload.team_role_id).to eq(original_role_id)
    end
  end
end
