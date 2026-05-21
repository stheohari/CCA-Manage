# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Audit Trail', type: :request do
  let(:admin) { create(:user, :system_admin, user_type: UserType::STAFF) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }

  before do
    create(:audit_log, description: 'Created a CCA', actor_name: 'Admin', occurred_at: 2.days.ago, associated: { 'primary' => { 'cca' => 'CCA 1' } }, data: {})
    create(:audit_log, description: 'Updated a Supplier', actor_name: 'Finance User', occurred_at: 1.day.ago, associated: { 'primary' => { 'supplier' => 'Supplier 1' }, 'user' => 'Finance User' }, data: {})
    create(:audit_log, description: 'Deleted a Request', actor_name: 'Safety User', occurred_at: 1.hour.ago, associated: { 'primary' => { 'purchase' => 'Request 1' } }, data: {})
  end

  describe 'GET /audit_trail' do
    context 'when user is a system admin' do
      before do
        login_as admin, scope: :user
      end

      it 'allows access and renders the audit trail index' do
        get '/audit_trail'
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Created a CCA')
        expect(response.body).to include('Updated a Supplier')
        expect(response.body).to include('Deleted a Request')
      end

      it 'filters by search term' do
        get '/audit_trail', params: { q: { description_or_actor_name_cont: 'Supplier' } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Updated a Supplier')
        expect(response.body).not_to include('Created a CCA')
      end

      it 'sorts the logs' do
        get '/audit_trail', params: { q: { sorts: 'occurred_at asc' } }
        expect(response).to have_http_status(:ok)
      end

      it 'filters by date range correctly' do
        get '/audit_trail', params: { q: { occurred_at_gteq: 3.days.ago.to_s, occurred_at_lteq: 1.day.ago.to_s } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Created a CCA')
        expect(response.body).not_to include('Deleted a Request')
      end

      it 'filters by primary associated type' do
        get '/audit_trail', params: { q: { with_primary_associated: ['cca'] } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Created a CCA')
        expect(response.body).to include('CCA 1')
        expect(response.body).not_to include('Updated a Supplier')
        expect(response.body).not_to include('Deleted a Request')
      end

      it 'filters by secondary associated type' do
        get '/audit_trail', params: { q: { with_secondary_associated: ['user'] } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Updated a Supplier')
        expect(response.body).not_to include('Created a CCA')
      end
    end

    context 'when user is not authorized (e.g. a student)' do
      before do
        login_as student, scope: :user
      end

      it 'denies access and redirects' do
        get '/audit_trail'
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('You are not authorised to perform that action.')
      end
    end

    context 'when user is not logged in' do
      it 'redirects to login' do
        get '/audit_trail'
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
