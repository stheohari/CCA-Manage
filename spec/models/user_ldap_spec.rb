# frozen_string_literal: true

require 'rails_helper'

# Covers the LDAP integration paths on User: the class methods that wrap
# SheffieldLdapLookup, the instance update_ldap_info, the LDAP-name
# aliases epi_cas reads off the model, and the development bypass on
# valid_ldap_authentication?.
RSpec.describe User, 'LDAP integration' do
  let(:identifier) { 'aca24bs' }
  let(:ldap_hash) do
    {
      uid:          ['ACA24BS'],
      givenname:    ['Anna'],
      sn:           ['Pakhaliuk'],
      displayname:  ['Anna Pakhaliuk'],
      mail:         ['ACA24BS@sheffield.ac.uk'],
      employeetype: ['Student'],
    }
  end

  def stub_ldap_hit(id = identifier, payload = ldap_hash)
    finder = instance_double(SheffieldLdapLookup::LdapFinder, lookup: payload)
    allow(SheffieldLdapLookup::LdapFinder).to receive(:new).with(id).and_return(finder)
  end

  def stub_ldap_miss(id = identifier)
    finder = instance_double(SheffieldLdapLookup::LdapFinder, lookup: nil)
    allow(SheffieldLdapLookup::LdapFinder).to receive(:new).with(id).and_return(finder)
  end

  # ---------------------------------------------------------------
  # Class methods that talk to LDAP
  # ---------------------------------------------------------------

  describe '.ldap_user_exists?' do
    it 'returns true when the LDAP lookup returns a payload' do
      stub_ldap_hit
      expect(described_class.ldap_user_exists?(identifier)).to be true
    end

    it 'returns false when the LDAP lookup returns nil' do
      stub_ldap_miss
      expect(described_class.ldap_user_exists?(identifier)).to be false
    end
  end

  describe '.get_basic_ldap_user_info' do
    it 'returns a normalised hash with downcased uid and email' do
      stub_ldap_hit
      info = described_class.get_basic_ldap_user_info(identifier)
      expect(info).to eq(
        username:     'aca24bs',
        first_name:   'Anna',
        surname:      'Pakhaliuk',
        display_name: 'Anna Pakhaliuk',
        email:        'aca24bs@sheffield.ac.uk',
      )
    end

    it 'returns nil when the LDAP lookup misses' do
      stub_ldap_miss
      expect(described_class.get_basic_ldap_user_info(identifier)).to be_nil
    end
  end

  describe '.get_ldap_user_account_type' do
    it 'returns the first employeetype entry' do
      stub_ldap_hit
      expect(described_class.get_ldap_user_account_type(identifier)).to eq('Student')
    end

    it 'returns nil when the LDAP lookup misses' do
      stub_ldap_miss
      expect(described_class.get_ldap_user_account_type(identifier)).to be_nil
    end
  end

  describe '.create_new_user_from_ldap' do
    it 'returns the existing user when the identifier matches a username' do
      existing = create(:user, username: 'aca24bs')
      result = described_class.create_new_user_from_ldap('aca24bs', UserType::ACADEMIC)
      expect(result).to eq(existing)
    end

    it 'returns the existing user when the identifier matches an email' do
      existing = create(:user, username: 'other_user', email: 'someone@sheffield.ac.uk')
      result = described_class.create_new_user_from_ldap('someone@sheffield.ac.uk', UserType::ACADEMIC)
      expect(result).to eq(existing)
    end

    it 'creates a new user from the LDAP payload when nothing matches locally' do
      stub_ldap_hit
      result = described_class.create_new_user_from_ldap(identifier, UserType::ACADEMIC)
      expect(result).to be_persisted
      expect(result.username).to   eq('aca24bs')
      expect(result.first_name).to eq('Anna')
      expect(result.surname).to    eq('Pakhaliuk')
      expect(result.email).to      eq('aca24bs@sheffield.ac.uk')
      expect(result.user_type).to  eq(UserType::ACADEMIC)
    end

    it 'returns nil when nothing matches locally and the LDAP lookup misses' do
      stub_ldap_miss
      expect(described_class.create_new_user_from_ldap(identifier, UserType::ACADEMIC)).to be_nil
    end
  end

  # ---------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------

  describe '#update_ldap_info' do
    let(:user) { build(:user, first_name: 'Old', surname: 'Name', email: 'old@example.com', user_type: nil) }

    it 'maps givenname to first_name and sn to surname' do
      user.update_ldap_info(givenname: 'Anna', sn: 'Pakhaliuk')
      expect(user.first_name).to eq('Anna')
      expect(user.surname).to    eq('Pakhaliuk')
    end

    it 'writes other recognised attributes through the matching setter' do
      user.update_ldap_info(email: 'new@example.com')
      expect(user.email).to eq('new@example.com')
    end

    it 'accepts string keys as well as symbol keys' do
      user.update_ldap_info('givenname' => 'Anna', 'sn' => 'Pakhaliuk')
      expect(user.first_name).to eq('Anna')
      expect(user.surname).to    eq('Pakhaliuk')
    end

    it 'silently ignores keys the model does not understand' do
      expect { user.update_ldap_info(not_a_real_key: 'whatever') }.not_to raise_error
    end

    it 'defaults user_type to NONE when it was nil before the update' do
      user.update_ldap_info(givenname: 'Anna')
      expect(user.user_type).to eq(UserType::NONE)
    end

    it 'leaves an existing user_type alone' do
      user.user_type = UserType::ACADEMIC
      user.update_ldap_info(givenname: 'Anna')
      expect(user.user_type).to eq(UserType::ACADEMIC)
    end
  end

  describe '#uid' do
    it 'returns the stored uid attribute when set' do
      user = build(:user, username: 'foo', uid: 'real-uid')
      expect(user.uid).to eq('real-uid')
    end

    it 'falls back to username when uid is not set' do
      user = User.new(username: 'foo')
      expect(user.uid).to eq('foo')
    end
  end

  describe '#givenname / #sn / #ou / #account_type' do
    let(:user) { build(:user, first_name: 'Anna', surname: 'Pakhaliuk') }

    it 'givenname returns first_name' do
      expect(user.givenname).to eq('Anna')
    end

    it 'sn returns surname' do
      expect(user.sn).to eq('Pakhaliuk')
    end

    it 'ou returns nil because the column is not stored locally' do
      expect(user.ou).to be_nil
    end

    it 'account_type returns nil because the column is not stored locally' do
      expect(user.account_type).to be_nil
    end
  end

  describe '#valid_ldap_authentication?' do
    it 'short circuits to true in development without calling super' do
      allow(Rails.env).to receive(:development?).and_return(true)
      user = build(:user)
      expect(user.valid_ldap_authentication?('anything')).to be true
    end
  end
end
