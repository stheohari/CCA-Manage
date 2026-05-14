# frozen_string_literal: true

require 'rails_helper'

RSpec.describe T05Permissions do
  let(:user) { create(:user, user_type: UserType::ACADEMIC) }
  let(:staff_user) { create(:user, user_type: UserType::STAFF) }
  let(:cca) { create(:cca) }
  let(:team_role_lead) { TeamRole.create!(role_name: 'academic_lead', role_type: RoleTypeAcademic::ACADEMIC_LEAD) }
  let(:team_role_student) { TeamRole.create!(role_name: 'student', role_type: RoleTypeAcademic::STUDENT) }

  describe 'type predicates' do
    describe 'student?' do
      it 'returns true for academic user without academic_lead access' do
        expect(user.student?).to be true
      end

      it 'returns false for staff user' do
        expect(staff_user.student?).to be false
      end

      it 'returns false for academic user who is an academic lead' do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead, assigned_by: user)
        expect(user.student?).to be false
      end
    end

    describe 'academic_lead?' do
      it 'returns true when user has active academic_lead AcademicAccess' do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead, assigned_by: user)
        expect(user.academic_lead?).to be true
      end

      it 'returns false when academic_lead access is revoked' do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead, assigned_by: user,
                               revoked_at: Time.current)
        expect(user.academic_lead?).to be false
      end
    end

    describe 'academic_coordinator?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::READ_ONLY_REVIEWER,
                            assigned_by: staff_user)
        expect(staff_user.academic_coordinator?).to be true
      end

      it 'returns false when revoked' do
        StaffAccess.create!(user: staff_user, role: RoleMee::READ_ONLY_REVIEWER, assigned_by: staff_user,
                            revoked_at: Time.current)
        expect(staff_user.academic_coordinator?).to be false
      end
    end

    describe 'global_manager?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::READ_ONLY_REVIEWER,
                            assigned_by: staff_user)
        expect(staff_user.global_manager?).to be true
      end

      it 'returns false when revoked' do
        StaffAccess.create!(user: staff_user, role: RoleMee::READ_ONLY_REVIEWER, assigned_by: staff_user,
                            revoked_at: Time.current)
        expect(staff_user.global_manager?).to be false
      end
    end

    it 'returns false when no access exists' do
      expect(user.academic_lead?).to be false
      expect(staff_user.safety_coordinator?).to be false
    end
  end

  describe 'staff role predicates' do
    describe 'safety_team?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::SAFETY_TEAM,
                            assigned_by: staff_user)
        expect(staff_user.safety_team?).to be true
      end

      it 'returns false when revoked' do
        StaffAccess.create!(user: staff_user, role: RoleMee::SAFETY_TEAM, assigned_by: staff_user,
                            revoked_at: Time.current)
        expect(staff_user.safety_team?).to be false
      end
    end

    describe 'safety_coordinator?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::SAFETY_COORDINATOR,
                            assigned_by: staff_user)
        expect(staff_user.safety_coordinator?).to be true
      end

      it 'returns false when revoked' do
        StaffAccess.create!(user: staff_user, role: RoleMee::SAFETY_COORDINATOR, assigned_by: staff_user,
                            revoked_at: Time.current)
        expect(staff_user.safety_coordinator?).to be false
      end
    end

    describe 'finance_team?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::FINANCE_TEAM,
                            assigned_by: staff_user)
        expect(staff_user.finance_team?).to be true
      end
    end

    describe 'finance_coordinator?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::FINANCE_COORDINATOR,
                            assigned_by: staff_user)
        expect(staff_user.finance_coordinator?).to be true
      end
    end

    describe 'cca_technician?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::CCA_TECHNICIAN, assigned_by: staff_user)
        expect(staff_user.cca_technician?).to be true
      end
    end

    describe 'system_admin?' do
      it 'returns true with active StaffAccess' do
        StaffAccess.create!(user: staff_user, role: RoleMee::ADMIN_TEAM, assigned_by: staff_user)
        expect(staff_user.system_admin?).to be true
      end
    end
  end

  describe '#cca_ids' do
    it 'returns the CCA IDs from active AcademicAccess' do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)
      expect(user.cca_ids).to eq([cca.id])
    end

    it 'returns empty array when no active access exists' do
      expect(user.cca_ids).to eq([])
    end

    it 'ignores revoked access' do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user,
                             revoked_at: Time.current)
      expect(user.cca_ids).to eq([])
    end
  end

  describe '#cca_role' do
    it 'returns the role_type from active AcademicAccess' do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead, assigned_by: user)
      expect(user.cca_role(cca.id)).to eq(RoleTypeAcademic::ACADEMIC_LEAD)
    end

    it 'raises ArgumentError when cca_id is omitted' do
      expect { user.cca_role }.to raise_error(ArgumentError)
    end
  end

  describe '#led_cca_ids' do
    it 'returns CCA IDs where user is academic_lead' do
      other_cca = create(:cca)
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead, assigned_by: user)
      AcademicAccess.create!(user: user, cca: other_cca, team_role: team_role_student,
                             assigned_by: user)
      expect(user.led_cca_ids).to eq([cca.id])
    end

    it 'returns empty array when no academic_lead access' do
      expect(user.led_cca_ids).to eq([])
    end

    it 'ignores revoked access' do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead, assigned_by: user,
                             revoked_at: Time.current)
      expect(user.led_cca_ids).to eq([])
    end
  end

  describe '#finance_trained?' do
    let(:finance_module) do
      TrainingModule.create!(title: 'Finance', description: 'Finance training', training_type: TrainingType::FINANCE)
    end
    let(:marker) { create(:user) }

    it 'returns true when completed finance training exists' do
      AssignedTraining.create!(training_id: finance_module.id, user_id: user.id, completed_at: Time.current,
                               marker_id: marker.id, creator_id: marker.id)
      expect(user.finance_trained?).to be true
    end

    it 'returns false when training not completed' do
      AssignedTraining.create!(training_id: finance_module.id, user_id: user.id, completed_at: Time.current,
                               marker_id: marker.id, creator_id: marker.id, discarded_at: Time.current)
      expect(user.finance_trained?).to be false
    end

    it 'returns false when training discarded' do
      AssignedTraining.create!(training_id: finance_module.id, user_id: user.id, completed_at: Time.current,
                               marker_id: marker.id, creator_id: marker.id, discarded_at: Time.current)
      expect(user.finance_trained?).to be false
    end
  end

  describe '#elevated_cca_ids' do
    let(:other_cca) { create(:cca) }
    let(:third_cca) { create(:cca) }
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance') do |m|
        m.description = 'Finance training'
        m.training_type = TrainingType::FINANCE
      end
    end
    let(:team_role_finance_officer) do
      TeamRole.find_or_create_by!(role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER)
    end
    let(:team_role_project_lead) do
      TeamRole.find_or_create_by!(role_name: 'Project Lead', role_type: RoleTypeAcademic::PROJECT_LEAD)
    end

    def grant_finance_training(target_user)
      AssignedTraining.create!(training_id: finance_module.id, user_id: target_user.id,
                               completed_at: Time.current, marker_id: target_user.id,
                               creator_id: target_user.id)
    end

    it 'returns an empty array when the user has no AcademicAccess' do
      grant_finance_training(user)
      expect(user.elevated_cca_ids).to eq([])
    end

    it 'returns an empty array when the user is finance-trained but only a plain student' do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_student, assigned_by: user)
      grant_finance_training(user)
      expect(user.elevated_cca_ids).to eq([])
    end

    it 'returns an empty array when the user has an elevated role but no finance training' do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_finance_officer, assigned_by: user)
      expect(user.elevated_cca_ids).to eq([])
    end

    it 'returns the CCA id when the user is finance officer + finance trained' do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_finance_officer, assigned_by: user)
      grant_finance_training(user)
      expect(user.elevated_cca_ids).to contain_exactly(cca.id)
    end

    it 'returns only the elevated CCAs for a multi-CCA member' do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_finance_officer, assigned_by: user)
      AcademicAccess.create!(user: user, cca: other_cca,
                             team_role: team_role_student, assigned_by: user)
      AcademicAccess.create!(user: user, cca: third_cca,
                             team_role: team_role_project_lead, assigned_by: user)
      grant_finance_training(user)

      expect(user.elevated_cca_ids).to contain_exactly(cca.id, third_cca.id)
    end

    it 'ignores revoked AcademicAccess rows' do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_finance_officer, assigned_by: user,
                             revoked_at: Time.current)
      grant_finance_training(user)
      expect(user.elevated_cca_ids).to eq([])
    end
  end
end
