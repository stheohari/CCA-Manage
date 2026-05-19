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

    it 'has many ccas through active_academic_accesses' do
      assoc = described_class.reflect_on_association(:ccas)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:through]).to eq(:active_academic_accesses)
    end

    it 'excludes ccas from revoked academic_accesses' do
      user = create(:user)
      active_cca   = create(:cca)
      revoked_cca  = create(:cca)
      team_role    = TeamRole.find_or_create_by!(role_type: RoleTypeAcademic::STUDENT, role_name: 'Member')

      AcademicAccess.create!(user: user, cca: active_cca,  team_role: team_role, assigned_by: user)
      AcademicAccess.create!(user: user, cca: revoked_cca, team_role: team_role, assigned_by: user, revoked_at: Time.current)

      expect(user.ccas).to contain_exactly(active_cca)
    end

    it 'excludes revoked rows from active_staff_accesses' do
      user = create(:user)
      active_role = StaffAccess.create!(
        user: user, role: RoleMee::SAFETY_TEAM, assigned_by: user
      )
      revoked_role = StaffAccess.create!(
        user: user, role: RoleMee::FINANCE_TEAM, assigned_by: user, revoked_at: 1.day.ago
      )

      expect(user.active_staff_accesses).to contain_exactly(active_role)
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

    it 'a discarded user cannot authenticate' do
      user = create(:user)
      expect(user.active_for_authentication?).to be true
      user.destroy!
      expect(user.reload.active_for_authentication?).to be false
    end
  end

  describe '#destroy honours restrict_with_error' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca) { create(:cca) }
    let(:team_role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end

    it 'raises when the user still has an active academic access' do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)

      expect { user.destroy! }.to raise_error(ActiveRecord::DeleteRestrictionError)
      expect(user.reload.discarded_at).to be_nil
    end

    it 'soft-deletes when all active dependents have been revoked first' do
      access = AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)
      access.update!(revoked_at: Time.current)

      expect { user.destroy! }.not_to raise_error
      expect(user.reload.discarded_at).to be_present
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
    it 'whitelists relevant user attributes' do
      expect(described_class.ransackable_attributes).to match_array(%w[first_name surname full_name username user_type user_created_at_date user_updated_at_date user_discarded_at_date])
    end
  end
end
