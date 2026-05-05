# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Staff Accesses', type: :request do
  let(:admin) { create(:user, :system_admin) }
  let(:staff_user) { create(:user, user_type: UserType::STAFF) }

  describe 'POST /staff_accesses/bulk_update' do
    context 'as admin' do
      before { login_as(admin, scope: :user) }

      it 'adds new staff roles' do
        post bulk_update_staff_accesses_path, params: {
          user_id: staff_user.id,
          add_roles: [RoleMee::SAFETY_TEAM, RoleMee::FINANCE_TEAM],
          user_lookup: staff_user.username
        }
        expect(response).to have_http_status(:see_other)
        expect(staff_user.staff_accesses.active.pluck(:role))
          .to include(RoleMee::SAFETY_TEAM, RoleMee::FINANCE_TEAM)
      end

      it 'removes existing staff roles' do
        access = StaffAccess.create!(
          user_id: staff_user.id,
          role: RoleMee::SAFETY_TEAM,
          assigned_by_id: admin.id
        )
        post bulk_update_staff_accesses_path, params: {
          user_id: staff_user.id,
          remove_access_ids: [access.id],
          user_lookup: staff_user.username
        }
        expect(response).to have_http_status(:see_other)
        expect(staff_user.staff_accesses.active.pluck(:role))
          .not_to include(RoleMee::SAFETY_TEAM)
      end

      it 'handles add and remove in one call' do
        access = StaffAccess.create!(
          user_id: staff_user.id,
          role: RoleMee::SAFETY_TEAM,
          assigned_by_id: admin.id
        )
        post bulk_update_staff_accesses_path, params: {
          user_id: staff_user.id,
          remove_access_ids: [access.id],
          add_roles: [RoleMee::FINANCE_TEAM],
          user_lookup: staff_user.username
        }
        expect(staff_user.staff_accesses.active.pluck(:role))
          .to contain_exactly(RoleMee::FINANCE_TEAM)
      end

      it 'redirects gracefully on validation errors' do
        post bulk_update_staff_accesses_path, params: {
          user_id: staff_user.id,
          add_roles: ['not_a_real_role'],
          user_lookup: staff_user.username
        }
        expect(response).to have_http_status(:see_other)
      end
    end

    context 'as a non-admin' do
      let(:academic) { create(:user, user_type: UserType::ACADEMIC) }
      before { login_as(academic, scope: :user) }

      it 'redirects to root' do
        post bulk_update_staff_accesses_path, params: {
          user_id: staff_user.id,
          add_roles: [RoleMee::SAFETY_TEAM]
        }
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
