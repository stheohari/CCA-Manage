require 'rails_helper'

describe 'Logging out' do
  # user = User.new(username: 'acb23ob', email: 'obrooks1@sheffield.ac.uk')
  # user.update_ldap_info(SheffieldLdapLookup::LdapFinder.new('acb23ob').lookup)
  before {
    User.create(
      username: 'acb23ob',
      first_name: 'Owen',
      surname: 'Brooks',
      email: 'obrooks1@sheffield.ac.uk',
      user_type: 'none',
      created_at: '2026-03-24 15:09:20.392969000 +0000',
      updated_at: '2026-03-24 15:26:40.825043000 +0000',
      uid: 'acb23ob',
      mail: 'obrooks1@sheffield.ac.uk',
      discarded_at: nil
    )
  }
  before { login_as User.find_by(username: 'acb23ob'), scope: :user }

  specify 'I can log out' do
    visit '/'
    expect(current_path.eql? '/usrs/sign_in')
    click_on 'Sign Out'
    expect(current_path.eql? '/users/sign_in')
  end
end