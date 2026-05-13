# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Manage Users', type: :request do
  let(:admin) { create(:user, :system_admin) }
  let(:academic) { create(:user, user_type: UserType::ACADEMIC) }
  let(:staff_user) { create(:user, user_type: UserType::STAFF) }
  let(:none_user) { create(:user, user_type: UserType::NONE) }

  describe 'GET /manage_users (index)' do
    context 'as admin' do
      before { login_as(admin, scope: :user) }

      it 'redirects to academics tab when no tab param' do
        get users_path
        expect(response).to have_http_status(:redirect)
      end

      it 'shows the academics tab' do
        academic
        get users_path(tab: 'academics', per_page: 10)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the staff tab' do
        staff_user
        get users_path(tab: 'staff', per_page: 10)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the unset tab' do
        none_user
        get users_path(tab: 'unset', per_page: 10)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the deactivated tab' do
        academic.update_columns(discarded_at: Time.current)
        get users_path(tab: 'deactivated', per_page: 10)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the create tab without a lookup' do
        get users_path(tab: 'create', per_page: 10)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the create tab with an LDAP miss' do
        allow(User).to receive(:get_basic_ldap_user_info).and_return(nil)
        get users_path(tab: 'create', per_page: 10, user_lookup: 'fake_user')
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('No UoS user found')
      end

      it 'shows the create tab with an LDAP hit' do
        allow(User).to receive(:get_basic_ldap_user_info).and_return(
          username: ['someone'],
          first_name: ['Some'],
          surname: ['One'],
          display_name: ['Some One'],
          email: ['some@sheffield.ac.uk']
        )
        allow(User).to receive(:get_ldap_user_account_type).and_return('staff')
        get users_path(tab: 'create', per_page: 10, user_lookup: 'someone')
        expect(response).to have_http_status(:ok)
      end

      it 'shows the staff-roles tab without a lookup' do
        get users_path(tab: 'staff-roles', per_page: 10)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the staff-roles tab with a valid staff user lookup' do
        get users_path(tab: 'staff-roles', per_page: 10, user_lookup: staff_user.username)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the staff-roles tab with a non-staff user' do
        get users_path(tab: 'staff-roles', per_page: 10, user_lookup: academic.username)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Cannot allocate staff roles')
      end

      it 'shows the staff-roles tab with no user found' do
        get users_path(tab: 'staff-roles', per_page: 10, user_lookup: 'no_one_here')
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('No user found')
      end
    end

    context 'as an academic' do
      before { login_as(academic, scope: :user) }

      it 'redirects to root' do
        get users_path(tab: 'academics', per_page: 10)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'GET /manage_users/:id' do
    before { login_as(admin, scope: :user) }

    it 'shows the user detail page' do
      get user_path(academic)
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /manage_users/:id/edit' do
    before { login_as(admin, scope: :user) }

    it 'renders the edit form' do
      get edit_user_path(academic)
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'PATCH /manage_users/:id (update)' do
    before { login_as(admin, scope: :user) }

    it 'updates the user type' do
      patch user_path(academic), params: { user: { user_type: UserType::STAFF } }
      expect(response).to have_http_status(:see_other)
      academic.reload
      expect(academic.user_type).to eq(UserType::STAFF)
    end
  end

  describe 'POST /manage_users/manual_create' do
    before { login_as(admin, scope: :user) }

    it 'creates a user via the LDAP factory method on success' do
      ldap_user = build(:user, user_type: UserType::ACADEMIC)
      allow(User).to receive(:create_new_user_from_ldap).and_return(ldap_user)
      allow(ldap_user).to receive(:save).and_return(true)

      post manual_create_users_path, params: {
        user_lookup: 'someone',
        user: { user_type: UserType::ACADEMIC }
      }
      expect(response).to have_http_status(:see_other)
    end

    it 'redirects with an alert on save failure' do
      ldap_user = build(:user, user_type: UserType::ACADEMIC)
      allow(User).to receive(:create_new_user_from_ldap).and_return(ldap_user)
      allow(ldap_user).to receive(:save).and_return(false)

      post manual_create_users_path, params: {
        user_lookup: 'someone',
        user: { user_type: UserType::ACADEMIC }
      }
      expect(response).to redirect_to(users_path(tab: 'create', user_lookup: 'someone'))
    end
  end

  describe 'DELETE /manage_users/:id' do
    before { login_as(admin, scope: :user) }

    it 'soft-deletes the user' do
      delete user_path(academic)
      academic.reload
      expect(academic.discarded_at).not_to be_nil
    end
  end

  describe 'PATCH /manage_users/:id/reactivate' do
    before { login_as(admin, scope: :user) }

    it 'restores a discarded user' do
      academic.update_columns(discarded_at: Time.current)
      patch reactivate_user_path(academic)
      academic.reload
      expect(academic.discarded_at).to be_nil
    end
  end

  describe 'CCA column on user management views' do
    let(:admin) { create(:user, :system_admin) }
    let(:academic) { create(:user, user_type: UserType::ACADEMIC, first_name: 'Cora', surname: 'CCA') }
    let(:cca_one) { create(:cca, title: 'Robotics Society') }
    let(:cca_two) { create(:cca, title: 'Formula Student') }
    let(:role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end

    before do
      AcademicAccess.create!(user: academic, cca: cca_one, team_role: role_student, assigned_by: admin)
      AcademicAccess.create!(user: academic, cca: cca_two, team_role: role_student, assigned_by: admin)
      login_as(admin, scope: :user)
    end

    it 'renders a CCAs column header on the academics tab' do
      get users_path(tab: 'academics', per_page: 10)
      expect(response.body).to match(/<th[^>]*>\s*CCAs\s*<\/th>/)
    end

    it 'lists every active CCA the user belongs to' do
      get users_path(tab: 'academics', per_page: 10)
      expect(response.body).to include('Robotics Society')
      expect(response.body).to include('Formula Student')
    end
  end
end
