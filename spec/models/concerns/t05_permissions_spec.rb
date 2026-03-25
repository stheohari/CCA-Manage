# frozen_string_literal: true

require 'rails_helper'

RSpec.describe T05Permissions, type: :model do
  # Ensure required TeamRole records exist
  before do
    %w[member finance_officer safety_officer project_lead].each do |role|
      TeamRole.find_or_create_by!(role_name: role) { |r| r.role_type = 'student' }
    end
    TeamRole.find_or_create_by!(role_name: 'academic_lead') { |r| r.role_type = 'academic' }
  end

  let(:user) { create(:user) }
  let(:cca)  { create(:cca) }

  # ================================================================
  # Type predicates
  # ================================================================
  describe 'type predicates' do
    it 'student? returns true for student user_type' do
      user.update!(user_type: 'student')
      expect(user.student?).to be true
      expect(user.academic_lead?).to be false
    end

    it 'academic_lead? returns true when user has active academic_lead AcademicAccess' do
      AcademicAccess.create!(user_id: user.id, cca_id: cca.id, role_name_id: 'academic_lead')
      expect(user.academic_lead?).to be true
      expect(user.student?).to be false
    end

    it 'academic_lead? returns false when academic_lead access is revoked' do
      AcademicAccess.create!(user_id: user.id, cca_id: cca.id, role_name_id: 'academic_lead',
                             revoked_at: Time.current)
      expect(user.academic_lead?).to be false
    end

    it 'academic_coordinator? returns true with active StaffAccess' do
      StaffAccess.create!(user_id: user.id, role: 'academic_coordinator')
      expect(user.academic_coordinator?).to be true
    end

    it 'academic_coordinator? returns false when revoked' do
      StaffAccess.create!(user_id: user.id, role: 'academic_coordinator', revoked_at: Time.current)
      expect(user.academic_coordinator?).to be false
    end

    it 'global_manager? returns true with active StaffAccess' do
      StaffAccess.create!(user_id: user.id, role: 'global_manager')
      expect(user.global_manager?).to be true
    end

    it 'global_manager? returns false when revoked' do
      StaffAccess.create!(user_id: user.id, role: 'global_manager', revoked_at: Time.current)
      expect(user.global_manager?).to be false
    end

    it 'returns false when no access exists' do
      expect(user.student?).to be false
      expect(user.academic_lead?).to be false
      expect(user.academic_coordinator?).to be false
      expect(user.global_manager?).to be false
    end
  end

  # ================================================================
  # Staff role predicates
  # ================================================================
  describe 'staff role predicates' do
    it 'safety_coordinator? returns true with active StaffAccess' do
      StaffAccess.create!(user_id: user.id, role: 'safety_coordinator')
      expect(user.safety_coordinator?).to be true
    end

    it 'safety_coordinator? returns false when revoked' do
      StaffAccess.create!(user_id: user.id, role: 'safety_coordinator', revoked_at: Time.current)
      expect(user.safety_coordinator?).to be false
    end

    it 'finance_coordinator? returns true with active StaffAccess' do
      StaffAccess.create!(user_id: user.id, role: 'finance_coordinator')
      expect(user.finance_coordinator?).to be true
    end

    it 'cca_technician? returns true with active StaffAccess' do
      StaffAccess.create!(user_id: user.id, role: 'cca_technician')
      expect(user.cca_technician?).to be true
    end

    it 'system_admin? returns true with active StaffAccess' do
      StaffAccess.create!(user_id: user.id, role: 'system_admin')
      expect(user.system_admin?).to be true
    end

    it 'returns false when no StaffAccess exists' do
      expect(user.safety_coordinator?).to be false
      expect(user.finance_coordinator?).to be false
    end
  end

  # ================================================================
  # CCA helpers
  # ================================================================
  describe '#cca_id' do
    it 'returns the CCA ID from active AcademicAccess' do
      Membership.create!(user_id: user.id, cca_id: cca.id)
      expect(user.cca_id).to eq(cca.id)
    end

    it 'returns nil when no active access exists' do
      expect(user.cca_id).to be_nil
    end

    it 'ignores revoked access' do
      Membership.create!(user_id: user.id, cca_id: cca.id, revoked_at: Time.current)
      expect(user.cca_id).to be_nil
    end
  end

  describe '#cca_role' do
    it 'returns the role_name_id from active AcademicAccess' do
      Membership.create!(user_id: user.id, cca_id: cca.id, role_name_id: 'finance_officer')
      expect(user.cca_role).to eq('finance_officer')
    end

    it 'returns nil when no active access exists' do
      expect(user.cca_role).to be_nil
    end
  end

  describe '#led_cca_ids' do
    it 'returns CCA IDs where user is academic_lead' do
      other_cca = create(:cca)
      AcademicAccess.create!(user_id: user.id, cca_id: cca.id, role_name_id: 'academic_lead')
      AcademicAccess.create!(user_id: user.id, cca_id: other_cca.id, role_name_id: 'academic_lead')
      expect(user.led_cca_ids).to contain_exactly(cca.id, other_cca.id)
    end

    it 'returns empty array when no academic_lead access' do
      expect(user.led_cca_ids).to eq([])
    end

    it 'ignores revoked access' do
      AcademicAccess.create!(user_id: user.id, cca_id: cca.id, role_name_id: 'academic_lead',
                             revoked_at: Time.current)
      expect(user.led_cca_ids).to eq([])
    end
  end

  # ================================================================
  # Training check
  # ================================================================
  describe '#finance_trained?' do
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance') { |m| m.description = 'Finance training' }
    end

    it 'returns true when completed finance training exists' do
      AssignedTraining.create!(training_id: finance_module.id, user_id: user.id,
                               completed_at: Time.current)
      expect(user.finance_trained?).to be true
    end

    it 'returns false when training not completed' do
      AssignedTraining.create!(training_id: finance_module.id, user_id: user.id, completed_at: nil)
      expect(user.finance_trained?).to be false
    end

    it 'returns false when training discarded' do
      AssignedTraining.create!(
        training_id: finance_module.id, user_id: user.id,
        completed_at: Time.current, discarded_at: Time.current
      )
      expect(user.finance_trained?).to be false
    end

    it 'returns false when no training record exists' do
      expect(user.finance_trained?).to be false
    end
  end
end
