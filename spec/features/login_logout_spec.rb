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
  end

  before { login_as User.find_by(username: 'acb23ob'), scope: :user }

  specify 'I can log out' do
    visit '/'
    expect(current_path).to eq('/')
    click_on 'Sign Out'
    expect(current_path).to eq('/users/sign_in')
  end
end
