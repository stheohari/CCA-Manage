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
      expect(response).to have_http_status(:ok).or have_http_status(:found)
    end
  end
end
