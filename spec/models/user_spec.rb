# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                 :bigint           not null, primary key
#  current_sign_in_at :datetime
#  current_sign_in_ip :string
#  discarded_at       :datetime
#  email              :string           not null
#  first_name         :string           not null
#  last_sign_in_at    :datetime
#  last_sign_in_ip    :string
#  mail               :string
#  sign_in_count      :integer          default(0), not null
#  surname            :string           not null
#  uid                :string
#  user_type          :string           not null
#  username           :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
# Indexes
#
#  index_users_on_email     (email)
#  index_users_on_username  (username) UNIQUE
#
require 'rails_helper'

RSpec.describe User do
  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build(:user)).to be_valid
    end

    it 'requires username' do
      u = build(:user, username: nil)
      expect(u).not_to be_valid
      expect(u.errors[:username]).to include("can't be blank")
    end

    it 'requires username to be unique' do
      create(:user, username: 'dup')
      u = build(:user, username: 'dup')
      expect(u).not_to be_valid
      expect(u.errors[:username]).to include('has already been taken')
    end

    it 'requires email' do
      u = build(:user, email: nil)
      expect(u).not_to be_valid
      expect(u.errors[:email]).to include("can't be blank")
    end

    it 'requires first_name' do
      u = build(:user, first_name: nil)
      expect(u).not_to be_valid
      expect(u.errors[:first_name]).to include("can't be blank")
    end

    it 'requires surname' do
      u = build(:user, surname: nil)
      expect(u).not_to be_valid
      expect(u.errors[:surname]).to include("can't be blank")
    end

    it 'rejects a user_type outside the UserType enum' do
      u = build(:user, user_type: 'not_a_real_type')
      expect(u).not_to be_valid
      expect(u.errors[:user_type]).to include('is not included in the list')
    end

    it 'accepts every valid UserType value' do
      UserType.values.each do |t|
        expect(build(:user, user_type: t)).to be_valid, "expected #{t.inspect} to be valid"
      end
    end
  end

  describe 'default user_type callback' do
    it 'defaults to ACADEMIC when none is provided' do
      u = described_class.new(
        username: 'ab12cd',
        email: 'ab12cd@sheffield.ac.uk',
        first_name: 'Ada',
        surname: 'Lovelace'
      )
      u.valid?
      expect(u.user_type).to eq(UserType::ACADEMIC)
    end

    it 'does not override a user_type explicitly set' do
      u = build(:user, user_type: UserType::STAFF)
      u.valid?
      expect(u.user_type).to eq(UserType::STAFF)
    end
  end

  describe 'associations' do
    it 'has many staff_accesses (dependent: :restrict_with_error)' do
      assoc = described_class.reflect_on_association(:staff_accesses)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:dependent]).to eq(:restrict_with_error)
    end

    it 'has many academic_accesses (dependent: :restrict_with_error)' do
      assoc = described_class.reflect_on_association(:academic_accesses)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:dependent]).to eq(:restrict_with_error)
    end

    it 'has many assigned_trainings (dependent: :restrict_with_error)' do
      assoc = described_class.reflect_on_association(:assigned_trainings)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:dependent]).to eq(:restrict_with_error)
    end

    it 'has many ccas through academic_accesses' do
      assoc = described_class.reflect_on_association(:ccas)
      expect(assoc.options[:through]).to eq(:academic_accesses)
    end

    it 'has many team_roles through academic_accesses' do
      assoc = described_class.reflect_on_association(:team_roles)
      expect(assoc.options[:through]).to eq(:academic_accesses)
    end

    it 'has many training_modules through assigned_trainings' do
      assoc = described_class.reflect_on_association(:training_modules)
      expect(assoc.options[:through]).to eq(:assigned_trainings)
    end

    it 'has many user_notifications (inverse_of: :receiver)' do
      assoc = described_class.reflect_on_association(:user_notifications)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:inverse_of]).to eq(:receiver)
    end

    it 'has many notifications through user_notifications' do
      assoc = described_class.reflect_on_association(:notifications)
      expect(assoc.options[:through]).to eq(:user_notifications)
    end

    it 'has many purchases (inverse_of: :requestor)' do
      assoc = described_class.reflect_on_association(:purchases)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:inverse_of]).to eq(:requestor)
    end

    it 'has many approval_steps (inverse_of: :reviewer)' do
      assoc = described_class.reflect_on_association(:approval_steps)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:inverse_of]).to eq(:reviewer)
    end
  end

  describe 'scopes' do
    let!(:active)    { create(:user) }
    let!(:discarded) { create(:user).tap(&:destroy) }

    it '.active excludes discarded users' do
      expect(described_class.active).to include(active)
      expect(described_class.active).not_to include(discarded)
    end

    it '.discarded includes only discarded users' do
      expect(described_class.discarded).to include(discarded)
      expect(described_class.discarded).not_to include(active)
    end
  end

  describe 'soft-delete' do
    it '#destroy sets discarded_at instead of removing the row' do
      u = create(:user)
      expect { u.destroy }.not_to change(described_class.unscoped, :count)
      expect(u.reload.discarded_at).to be_present
    end

    it '#destroy! sets discarded_at instead of removing the row' do
      u = create(:user)
      expect { u.destroy! }.not_to change(described_class.unscoped, :count)
      expect(u.reload.discarded_at).to be_present
    end
  end

  describe '#full_name' do
    it 'joins first_name and surname with a single space' do
      u = build(:user, first_name: 'Ada', surname: 'Lovelace')
      expect(u.full_name).to eq('Ada Lovelace')
    end

    it 'strips surrounding whitespace when one part is blank' do
      u = build(:user, first_name: 'Ada', surname: '')
      expect(u.full_name).to eq('Ada')
    end
  end

  describe '#name_with_initial' do
    it 'returns first initial followed by surname' do
      u = build(:user, first_name: 'Ada', surname: 'Lovelace')
      expect(u.name_with_initial).to eq('A. Lovelace')
    end
  end

  describe '#safety_trained? / #training_completed? (REQ-32, REQ-33)' do
    let(:user)   { create(:user) }
    let(:safety) { create(:training_module, title: 'Safety') }
    let(:other)  { create(:training_module, title: 'Electrical') }

    it 'returns false when there is no assigned safety training' do
      expect(user.safety_trained?).to be false
    end

    it 'returns false when the safety training is assigned but incomplete' do
      create(:assigned_training, :pending, user: user, training_module: safety)
      expect(user.safety_trained?).to be false
    end

    it 'returns true when the safety training is completed' do
      create(:assigned_training, :completed, user: user, training_module: safety)
      expect(user.safety_trained?).to be true
    end

    it 'training_completed? looks up a specific module by title' do
      create(:assigned_training, :completed, user: user, training_module: other)
      expect(user.training_completed?('Electrical')).to be true
      expect(user.training_completed?('Safety')).to be false
    end

    it 'ignores discarded assigned_trainings' do
      at = create(:assigned_training, :completed, user: user, training_module: safety)
      at.destroy
      expect(user.safety_trained?).to be false
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists first_name and surname' do
      expect(described_class.ransackable_attributes).to match_array(%w[first_name surname])
    end
  end

  describe '#ldap_user_exists?' do
    context "when a valid user's username is given" do
      it 'returns true' do
        expect(described_class.ldap_user_exists?('acb23ob')).to be true
      end
    end

    context "when a valid user's email is given" do
      it 'returns true' do
        expect(described_class.ldap_user_exists?('obrooks1@sheffield.ac.uk')).to be true
      end
    end

    context 'when a username not in the system is given' do
      it 'returns false' do
        expect(described_class.ldap_user_exists?('invalid')).to be false
      end
    end

    context 'when an email not in the system is given' do
      it 'returns false' do
        expect(described_class.ldap_user_exists?('o@sheffield.ac.uk')).to be false
      end
    end

    context 'when a blank string is provided' do
      it 'returns false' do
        expect(described_class.ldap_user_exists?('')).to be false
      end
    end

    context 'when nil is provided' do
      it 'returns false' do
        expect(described_class.ldap_user_exists?(nil)).to be false
      end
    end
  end

  describe '#get_ldap_user_account_type' do
    context "when a valid user's username is given" do
      it "returns the user's information" do
        expect(described_class.get_basic_ldap_user_info('acb23ob')).to eq(
          {
            first_name: ['Owen'],
            surname: ['Brooks'],
            display_name: ['Owen Brooks'],
            email: ['OBrooks1@sheffield.ac.uk']
          }
        )
      end
    end

    context "when a valid user's email is given" do
      it "returns the user's information" do
        expect(described_class.get_basic_ldap_user_info('obrooks1@sheffield.ac.uk')).to eq(
          {
            first_name: ['Owen'],
            surname: ['Brooks'],
            display_name: ['Owen Brooks'],
            email: ['OBrooks1@sheffield.ac.uk']
          }
        )
      end
    end

    context 'when a username not in the system is given' do
      it 'returns nil' do
        expect(described_class.get_basic_ldap_user_info('invalid')).to be_nil
      end
    end

    context 'when an email not in the system is given' do
      it 'returns nil' do
        expect(described_class.get_basic_ldap_user_info('o@sheffield.ac.uk')).to be_nil
      end
    end

    context 'when a blank string is provided' do
      it 'returns nil' do
        expect(described_class.get_basic_ldap_user_info('')).to be_nil
      end
    end

    context 'when nil is provided' do
      it 'returns nil' do
        expect(described_class.get_basic_ldap_user_info(nil)).to be_nil
      end
    end
  end

  describe '#get_basic_ldap_user_info' do
    context "when a valid student's username is given" do
      it "returns the user's role type" do
        expect(described_class.get_ldap_user_account_type('acb23ob')).to eq(
          ['student']
        )
      end
    end

    context "when a valid student's email is given" do
      it "returns the user's role type" do
        expect(described_class.get_ldap_user_account_type('obrooks1@sheffield.ac.uk')).to eq(
          ['student']
        )
      end
    end
    
    context "when a valid staff member's username is given" do
      it "returns the user's role type" do
        expect(described_class.get_ldap_user_account_type('el1jss')).to eq(
          ['staff']
        )
      end
    end
    
    context "when a valid staff member's email is given" do
      it "returns the user's role type" do
        expect(described_class.get_ldap_user_account_type('j.screaton@sheffield.ac.uk')).to eq(
          ['staff']
        )
      end
    end

    context 'when a username not in the system is given' do
      it 'returns nil' do
        expect(described_class.get_ldap_user_account_type('invalid')).to be_nil
      end
    end

    context 'when an email not in the system is given' do
      it 'returns nil' do
        expect(described_class.get_ldap_user_account_type('o@sheffield.ac.uk')).to be_nil
      end
    end

    context 'when a blank string is provided' do
      it 'returns nil' do
        expect(described_class.get_ldap_user_account_type('')).to be_nil
      end
    end

    context 'when nil is provided' do
      it 'returns nil' do
        expect(described_class.get_ldap_user_account_type(nil)).to be_nil
      end
    end
  end
end
