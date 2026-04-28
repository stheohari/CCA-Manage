# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Errors' do
  describe '404 Not Found' do
    before do
      user = User.create!(username: 'testuser', first_name: 'Test', surname: 'User',
                          email: 'test@example.com', user_type: UserType::NONE)
      login_as user, scope: :user
    end

    it 'shows the not found page for an unknown route', :error_page do
      get '/nonexistent_page'
      expect(response.body).to include('Page not found')
    end
  end

  describe '500 Internal Server Error' do
    before do
      user = User.create!(username: 'testuser', first_name: 'Test', surname: 'User',
                          email: 'test@example.com', user_type: UserType::NONE)
      login_as user, scope: :user
    end

    it 'renders the 500 page', :error_page do
      get '/500'
      expect(response.body).to include('Something went wrong')
    end
  end

  describe 'error pages work without authentication' do
    it '404 page renders without login', :error_page do
      get '/404'
      expect(response.body).to include('Page not found')
    end

    it '500 page renders without login', :error_page do
      get '/500'
      expect(response.body).to include('Something went wrong')
    end
  end
end
