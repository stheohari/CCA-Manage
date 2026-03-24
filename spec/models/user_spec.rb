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

RSpec.describe User, type: :model do
  it 'makes sure the association between user and role works correctly' do
    cca = Cca.create!(title: "CCA 1", description: "This is a CCA", risk_assessment_url: "http://example.com")
    user = User.create!(email: "b@sheffield.ac.uk", first_name: "Bob", surname: "Smith", user_type: "staff", username: "aca24bs")
    team_role = TeamRole.create!(role_name: "Big boss", role_type: "safety")
    AcademicAccess.create!(assigned_by_id: user.id, cca_id: cca.id, team_role_id: team_role.id, user_id: user.id)
    expect(user.team_roles.length).to eq(1)
  end

  describe '#full_name' do
    it 'returns first name and surname' do
      user = build(:user, first_name: 'Anna', surname: 'Pakhaliuk')
      expect(user.full_name).to eq('Anna Pakhaliuk')
    end

    it 'strips whitespace when surname is blank' do
      user = build(:user, first_name: 'Anna', surname: '')
      expect(user.full_name).to eq('Anna')
    end
  end

  describe '#destroy (soft delete)' do
    it 'sets discarded_at instead of deleting' do
      user = create(:user)
      user.destroy
      expect(user.reload.discarded_at).to be_present
    end

    it 'is included in discarded scope' do
      user = create(:user)
      user.destroy
      expect(User.discarded).to include(user)
    end

    it 'is excluded from active scope' do
      user = create(:user)
      user.destroy
      expect(User.active).not_to include(user)
    end
  end

  describe '#update_ldap_info' do
    let(:user) { create(:user) }

    it 'maps givenname to first_name' do
      user.update_ldap_info({ 'givenname' => 'NewFirst' })
      expect(user.first_name).to eq('NewFirst')
    end

    it 'maps sn to surname' do
      user.update_ldap_info({ 'sn' => 'NewSurname' })
      expect(user.surname).to eq('NewSurname')
    end

    it 'maps email directly' do
      user.update_ldap_info({ 'email' => 'new@sheffield.ac.uk' })
      expect(user.email).to eq('new@sheffield.ac.uk')
    end

    it 'skips unknown keys' do
      expect { user.update_ldap_info({ 'unknown_field' => 'value' }) }.not_to raise_error
    end

    it 'sets user_type to none if nil' do
      user.user_type = nil
      user.update_ldap_info({})
      expect(user.user_type).to eq(UserType::NONE)
    end


    it 'does not override existing user_type' do
      user.update_ldap_info({})
      expect(user.user_type).to eq(UserType::ACADEMIC)
    end
  end

  describe '#valid_ldap_authentication?' do
    it 'returns true in development' do
      user = create(:user)
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('development'))
      expect(user.valid_ldap_authentication?('any_password')).to be true
    end
  end


  describe '#set_default_user_type' do
    it 'sets academic as default user_type on create' do
      user = User.create!(username: 'test123', email: 'test@sheffield.ac.uk', first_name: 'Test', surname: 'User')
      expect(user.user_type).to eq(UserType::ACADEMIC)
    end

    it 'does not override explicit user_type' do
      user = User.create!(username: 'test456', email: 'test2@sheffield.ac.uk', first_name: 'Test', surname: 'User', user_type: UserType::STAFF)
      expect(user.user_type).to eq(UserType::STAFF)
    end
  end

  describe '#safety_trained?' do
    let(:user) { create(:user) }
    let(:safety_module) { TrainingModule.create!(title: 'Safety', description: 'Safety training') }

    it 'returns false when no safety training' do
      expect(user.safety_trained?).to be false
    end

    it 'returns true when safety training completed' do
      AssignedTraining.create!(user: user, training_module: safety_module, completed_at: Time.current, marker_id: user.id, creator_id: user.id)
      expect(user.safety_trained?).to be true
    end
  end

  describe '#training_completed?' do
    let(:user) { create(:user) }

    it 'returns false for nonexistent module' do
      expect(user.training_completed?('Nonexistent')).to be false
    end

    it 'returns true when training completed' do
      tm = TrainingModule.create!(title: 'Custom', description: 'Custom training')
      AssignedTraining.create!(user: user, training_module: tm, completed_at: Time.current, marker_id: user.id, creator_id: user.id)
      expect(user.training_completed?('Custom')).to be true
    end

    it 'returns false when training is discarded' do
      tm = TrainingModule.create!(title: 'Discarded', description: 'Discarded training')
      AssignedTraining.create!(user: user, training_module: tm, completed_at: Time.current, marker_id: user.id, creator_id: user.id, discarded_at: Time.current)
      expect(user.training_completed?('Discarded')).to be false
    end
  end

  describe 'scopes' do
    it '.active returns non-discarded users' do
      active_user = create(:user)
      discarded_user = create(:user)
      discarded_user.destroy
      expect(User.active).to include(active_user)
      expect(User.active).not_to include(discarded_user)
    end

    it '.discarded returns discarded users' do
      user = create(:user)
      user.destroy
      expect(User.discarded).to include(user)
    end
  end
end
