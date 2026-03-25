# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it 'has many memberships' do
      user = create(:user)
      create(:membership, user: user)
      expect(user.memberships.count).to eq(1)
    end

    it 'has many staff_accesses' do
      user = create(:user)
      StaffAccess.create!(user_id: user.id, role: 'cca_technician')
      expect(user.staff_accesses.count).to eq(1)
    end

    it 'has many academic_accesses' do
      TeamRole.find_or_create_by!(role_name: 'academic_lead', role_type: 'academic')
      user = create(:user)
      create(:academic_access, user: user, role_name_id: 'academic_lead')
      expect(user.academic_accesses.count).to eq(1)
    end
  end

  describe '#student?' do
    it 'returns true when user_type is student' do
      expect(build(:user, :student).student?).to be true
    end

    it 'returns false for other types' do
      expect(build(:user, user_type: 'academic').student?).to be false
      expect(build(:user, user_type: nil).student?).to be false
    end
  end

  describe '#cca_id' do
    it 'returns the active membership CCA id' do
      user = create(:user)
      cca = create(:cca)
      create(:membership, user: user, cca: cca)
      expect(user.cca_id).to eq(cca.id)
    end

    it 'returns nil when no active membership' do
      expect(create(:user).cca_id).to be_nil
    end

    it 'returns nil when membership is revoked' do
      user = create(:user)
      create(:membership, :revoked, user: user)
      expect(user.reload.cca_id).to be_nil
    end
  end

  describe '#cca_role' do
    it 'returns the role_name_id from active membership' do
      TeamRole.find_or_create_by!(role_name: 'finance_officer', role_type: 'student')
      user = create(:user)
      create(:membership, :finance_officer, user: user)
      expect(user.cca_role).to eq('finance_officer')
    end

    it 'returns nil for a regular member' do
      user = create(:user)
      create(:membership, user: user)
      expect(user.cca_role).to be_nil
    end
  end

  describe '#finance_trained?' do
    it 'returns true with completed, non-invalidated finance training' do
      user = create(:user)
      finance_mod = create(:training_module, :finance)
      AssignedTraining.create!(user_id: user.id, training_module: finance_mod,
                               completed_at: 1.day.ago)
      expect(user.finance_trained?).to be true
    end

    it 'returns false without any training' do
      expect(create(:user).finance_trained?).to be false
    end

    it 'returns false when training is not completed' do
      user = create(:user)
      finance_mod = create(:training_module, :finance)
      # DB default sets completed_at to CURRENT_TIMESTAMP, so create then clear it
      at = AssignedTraining.create!(user_id: user.id, training_module: finance_mod)
      at.update_column(:completed_at, nil)
      expect(user.finance_trained?).to be false
    end

    it 'returns false when training is invalidated' do
      user = create(:user)
      finance_mod = create(:training_module, :finance)
      AssignedTraining.create!(user_id: user.id, training_module: finance_mod,
                               completed_at: 2.days.ago, discarded_at: 1.day.ago)
      expect(user.finance_trained?).to be false
    end
  end

  describe '#academic_lead?' do
    it 'returns true with active academic_lead access' do
      TeamRole.find_or_create_by!(role_name: 'academic_lead', role_type: 'academic')
      user = create(:user)
      create(:academic_access, user: user, role_name_id: 'academic_lead')
      expect(user.academic_lead?).to be true
    end

    it 'returns false without access' do
      expect(create(:user).academic_lead?).to be false
    end

    it 'returns false when access is revoked' do
      TeamRole.find_or_create_by!(role_name: 'academic_lead', role_type: 'academic')
      user = create(:user)
      create(:academic_access, user: user, role_name_id: 'academic_lead', revoked_at: 1.day.ago)
      expect(user.academic_lead?).to be false
    end
  end

  describe '#led_cca_ids' do
    it 'returns CCA ids where user is academic lead' do
      TeamRole.find_or_create_by!(role_name: 'academic_lead', role_type: 'academic')
      user = create(:user)
      cca1 = create(:cca)
      cca2 = create(:cca)
      create(:academic_access, user: user, cca: cca1, role_name_id: 'academic_lead')
      create(:academic_access, user: user, cca: cca2, role_name_id: 'academic_lead')
      expect(user.led_cca_ids).to contain_exactly(cca1.id, cca2.id)
    end
  end

  describe '#academic_coordinator?' do
    it 'returns true with active staff_access' do
      user = create(:user)
      StaffAccess.create!(user_id: user.id, role: 'academic_coordinator')
      expect(user.academic_coordinator?).to be true
    end

    it 'returns false when revoked' do
      user = create(:user)
      StaffAccess.create!(user_id: user.id, role: 'academic_coordinator', revoked_at: 1.day.ago)
      expect(user.academic_coordinator?).to be false
    end
  end

  describe 'staff role methods' do
    %w[safety_coordinator finance_coordinator cca_technician system_admin
       global_manager].each do |role|
      describe "##{role}?" do
        it 'returns true with active staff_access' do
          user = create(:user)
          StaffAccess.create!(user_id: user.id, role: role)
          expect(user.send(:"#{role}?")).to be true
        end

        it 'returns false without access' do
          expect(create(:user).send(:"#{role}?")).to be false
        end

        it 'returns false when revoked' do
          user = create(:user)
          StaffAccess.create!(user_id: user.id, role: role, revoked_at: 1.day.ago)
          expect(user.send(:"#{role}?")).to be false
        end
      end
    end
  end

  describe '#full_name' do
    it 'concatenates first_name and surname' do
      user = build(:user, first_name: 'Anna', surname: 'Smith')
      expect(user.full_name).to eq('Anna Smith')
    end
  end
end
