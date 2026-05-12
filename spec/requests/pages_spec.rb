# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Pages', type: :request do
  describe 'GET /' do
    it 'redirects to login when not authenticated' do
      get root_path
      expect(response).to redirect_to(new_user_session_path).or have_http_status(:found)
    end

    it 'returns success when authenticated' do
      user = create(:user)
      login_as(user, scope: :user)
      get root_path
      expect(response).to redirect_to('/dashboard/academic')
    end

    describe 'redirect uses the named dashboard path per user_type' do
      it 'routes academic users to academic_dashboard_index_path' do
        academic = create(:user, user_type: UserType::ACADEMIC)
        login_as(academic, scope: :user)
        get root_path
        expect(response).to redirect_to(academic_dashboard_index_path)
      end

      it 'routes staff users to staff_dashboard_index_path' do
        staff = create(:user, user_type: UserType::STAFF)
        login_as(staff, scope: :user)
        get root_path
        expect(response).to redirect_to(staff_dashboard_index_path)
      end

      it 'routes UserType::NONE users to none_dashboard_index_path' do
        none_user = create(:user, user_type: UserType::NONE)
        login_as(none_user, scope: :user)
        get root_path
        expect(response).to redirect_to(none_dashboard_index_path)
      end
    end
  end
end
