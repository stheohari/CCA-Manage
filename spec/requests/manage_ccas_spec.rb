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
end
