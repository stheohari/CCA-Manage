require 'rails_helper'

describe 'Logging out' do
  # user = User.new(username: 'acb23ob', email: 'obrooks1@sheffield.ac.uk')
  # user.update_ldap_info(SheffieldLdapLookup::LdapFinder.new('acb23ob').lookup)
  before { login_as User.where(username: 'acb23ob'), scope: :user }

  specify 'I can log out' do
    visit '/'
    expect(current_path.eql? '/')
    click_on 'Sign Out'
    expect(current_path.eql? '/users/sign_in')
  end
end