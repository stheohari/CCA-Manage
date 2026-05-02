# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Staff Dashboard', type: :request do
  let(:academic) { create(:user, user_type: UserType::ACADEMIC) }

  describe 'GET /dashboard/staff' do
    context 'as safety team' do
      let(:user) { create(:user, :safety_team) }
      before { login_as(user, scope: :user) }

      it 'renders the dashboard' do
        get '/dashboard/staff'
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Safety Team')
        expect(response.body).to include('Pending your safety review')
      end
    end

    context 'as finance team' do
      let(:user) { create(:user, :finance_team) }
      before { login_as(user, scope: :user) }

      it 'renders the dashboard' do
        get '/dashboard/staff'
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Finance Team')
        expect(response.body).to include('Pending your finance review')
      end
    end

    context 'as CCA technician' do
      let(:user) { create(:user, :cca_technician) }
      before { login_as(user, scope: :user) }

      it 'renders the dashboard' do
        get '/dashboard/staff'
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('CCA Technician')
        expect(response.body).to include('Approved purchases awaiting order')
      end
    end

    context 'as an academic' do
      before { login_as(academic, scope: :user) }

      it 'redirects to root' do
        get '/dashboard/staff'
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
