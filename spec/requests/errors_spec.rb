# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Errors' do
  before do
    User.create!(
      username: 'acb23ob',
      first_name: 'Owen',
      surname: 'Brooks',
      email: 'obrooks1@sheffield.ac.uk',
      user_type: UserType::NONE
    )
    login_as User.find_by(username: 'acb23ob'), scope: :user
  end

  describe 'Errors' do
    context 'when a 404 error is triggered' do
      it 'redirects to not found page' do
        get '/nonexistent_page'
        expect(response.body).to include('The page you are looking for cannot be found.')
      end
    end
  end
end
