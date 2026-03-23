require 'rails_helper'

describe 'Logging out' do
  before { login_as 'acb23ob', scope: :user }

  specify 'I can log out' do
    visit '/'
    current_path.should == '/'
    click_on 'Sign Out'
    current_path.should == '/users/sign_in'
  end
end