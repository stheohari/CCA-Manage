# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Team roles management', type: :request do
  let(:admin)   { create(:user, :system_admin, user_type: UserType::STAFF) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }

  describe 'as a system administrator' do
    before { login_as admin, scope: :user }

    it 'creates a team role' do
      expect {
        post team_roles_path, params: { team_role: { role_name: 'Equipment Officer', role_type: RoleTypeAcademic::CUSTOM } }
      }.to change(TeamRole, :count).by(1)
      expect(response).to have_http_status(:see_other).or have_http_status(:found)
    end

    it 'rejects an invalid team role' do
      expect {
        post team_roles_path, params: { team_role: { role_name: '', role_type: RoleTypeAcademic::CUSTOM } }
      }.not_to change(TeamRole, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'updates a team role' do
      tr = TeamRole.create!(role_name: 'Old Name', role_type: RoleTypeAcademic::CUSTOM)
      patch team_role_path(tr), params: { team_role: { role_name: 'New Name', role_type: RoleTypeAcademic::CUSTOM } }
      expect(tr.reload.role_name).to eq('New Name')
    end

    it 'soft-deletes a role and reassigns its members to Student' do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
      cca = Cca.create!(title: 'T', description: 'D', risk_assessment_url: 'https://example.com/ra.pdf')
      custom = TeamRole.create!(role_name: 'Captain', role_type: RoleTypeAcademic::CUSTOM)
      user = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: user, cca: cca, team_role: custom, assigned_by_id: admin.id)

      delete team_role_path(custom)

      expect(custom.reload.discarded_at).to be_present
      expect(
        AcademicAccess.active.find_by(user_id: user.id, cca_id: cca.id).team_role.role_type
      ).to eq(RoleTypeAcademic::STUDENT)
    end
  end

  describe 'as a non-admin' do
    before { login_as student, scope: :user }

    it 'is denied creating a team role' do
      expect {
        post team_roles_path, params: { team_role: { role_name: 'X', role_type: RoleTypeAcademic::CUSTOM } }
      }.not_to change(TeamRole, :count)
      expect(response).not_to have_http_status(:ok)
    end
  end
end