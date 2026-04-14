# frozen_string_literal: true

require 'rails_helper'

describe 'Logging out' do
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

  specify 'I can log out' do
    visit '/'
    expect(page).to have_current_path('/dashboard/none', ignore_query: true)
    click_on 'Sign Out'
    expect(page).to have_current_path('/users/sign_in', ignore_query: true)
  end
end
