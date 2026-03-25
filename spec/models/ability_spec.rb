# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ability, type: :model do
  subject(:ability) { Ability.new(user) }

  let(:cca)       { create(:cca) }
  let(:other_cca) { create(:cca) }
  let(:team_role_student) { TeamRole.find_or_create_by!(role_name: RoleTypeAcademic::STUDENT, role_type: RoleTypeAcademic::STUDENT) }
  let(:team_role_lead) { TeamRole.find_or_create_by!(role_name: RoleTypeAcademic::ACADEMIC_LEAD, role_type: RoleTypeAcademic::ACADEMIC_LEAD) }
  let(:team_role_finance) { TeamRole.find_or_create_by!(role_name: RoleTypeAcademic::FINANCE_OFFICER, role_type: RoleTypeAcademic::FINANCE_OFFICER) }

  # ================================================================
  # Unauthenticated user
  # ================================================================
  describe 'unauthenticated user (nil)' do
    let(:user) { nil }

    it 'cannot do anything' do
      is_expected.not_to be_able_to(:read, :global_purchases)
    end
  end

  # ================================================================
  # Authenticated user with no role / no CCA
  # ================================================================
  describe 'authenticated user with no role' do
    let(:user) { create(:user) }

    it 'can view global purchases' do
      is_expected.to be_able_to(:read, :global_purchases)
    end

    it 'cannot read any specific CCA' do
      is_expected.not_to be_able_to(:read, cca)
    end
  end

  # ================================================================
  # Student — base permissions (no finance training)
  # ================================================================
  describe 'student (no finance training)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)
    end

    it 'can read own CCA purchases' do
      purchase = Purchase.create!(requestor: user, cca: cca, supplier: create(:supplier), budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      is_expected.to be_able_to(:read, purchase)
    end

    it 'can view own CCA members' do
      access = AcademicAccess.where(cca: cca).first
      is_expected.to be_able_to(:read, access)
    end

    it 'cannot create purchase requests without finance training' do
      is_expected.not_to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end
  end

  # ================================================================
  # Student — with finance training
  # ================================================================
  describe 'student (finance trained)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:finance_module) { TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training') }

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)
      AssignedTraining.create!(user: user, training_module: finance_module, completed_at: Time.current, marker_id: user.id, creator_id: user.id)
    end

    it 'can create purchase requests for own CCA' do
      is_expected.to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end

    it 'cannot create purchase requests for another CCA' do
      is_expected.not_to be_able_to(:create, Purchase.new(cca_id: other_cca.id))
    end
  end

  # ================================================================
  # Student — Finance Officer
  # ================================================================
  describe 'student finance officer' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:finance_module) { TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training') }

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_finance, assigned_by: user)
      AssignedTraining.create!(user: user, training_module: finance_module, completed_at: Time.current, marker_id: user.id, creator_id: user.id)
    end

    it 'can view own CCA budget' do
      budget = create(:budget, cca: cca)
      is_expected.to be_able_to(:read, budget)
    end

    it 'cannot view other CCA budget' do
      budget = create(:budget, cca: other_cca)
      is_expected.not_to be_able_to(:read, budget)
    end
  end

  # ================================================================
  # Academic Lead
  # ================================================================
  describe 'academic lead' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead, assigned_by: user)
    end

    it 'can read assigned CCA' do
      is_expected.to be_able_to(:read, cca)
    end

    it 'cannot read unassigned CCA' do
      is_expected.not_to be_able_to(:read, other_cca)
    end

    it 'can view assigned CCA budget' do
      budget = create(:budget, cca: cca)
      is_expected.to be_able_to(:read, budget)
    end
  end

  # ================================================================
  # Academic Coordinator
  # ================================================================
  describe 'academic coordinator' do
    let(:user) { create(:user, :academic_coordinator, user_type: UserType::STAFF) }

    it 'can read all CCAs' do
      is_expected.to be_able_to(:read, cca)
      is_expected.to be_able_to(:read, other_cca)
    end

    it 'can read all purchases' do
      is_expected.to be_able_to(:read, Purchase)
    end
  end

  # ================================================================
  # Safety Coordinator
  # ================================================================
  describe 'safety coordinator' do
    let(:user) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }

    it 'can view analytics dashboard' do
      is_expected.to be_able_to(:read, :analytics_dashboard)
    end

    it 'can mark safety training' do
      is_expected.to be_able_to(:mark_safety_training, AssignedTraining)
    end
  end

  # ================================================================
  # Finance Coordinator
  # ================================================================
  describe 'finance coordinator' do
    let(:user) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }

    it 'can manage budgets' do
      is_expected.to be_able_to(:manage, Budget)
    end

    it 'can import suppliers via CSV' do
      is_expected.to be_able_to(:import, Supplier)
    end

    it 'can view analytics dashboard' do
      is_expected.to be_able_to(:read, :analytics_dashboard)
    end
  end

  # ================================================================
  # CCA Technician
  # ================================================================
  describe 'CCA technician' do
    let(:user) { create(:user, :cca_technician, user_type: UserType::STAFF) }

    it 'can manage academic accesses' do
      is_expected.to be_able_to(:manage, AcademicAccess)
    end

    it 'can mark training completion' do
      is_expected.to be_able_to(:mark_finance_training, AssignedTraining)
      is_expected.to be_able_to(:mark_safety_training, AssignedTraining)
    end
  end

  # ================================================================
  # System Administrator
  # ================================================================
  describe 'system administrator' do
    let(:user) { create(:user, :system_admin, user_type: UserType::STAFF) }

    it 'can manage academic accesses' do
      is_expected.to be_able_to(:manage, AcademicAccess)
    end

    it 'can assign roles to users' do
      is_expected.to be_able_to(:assign_role, User)
    end

    it 'can manage training types' do
      is_expected.to be_able_to(:manage, TrainingModule)
    end

    it 'can mark finance training' do
      is_expected.to be_able_to(:mark_finance_training, AssignedTraining)
    end
  end

  # ================================================================
  # Global Manager (stretch goal)
  # ================================================================
  describe 'global manager' do
    let(:user) { create(:user, :global_manager, user_type: UserType::STAFF) }

    it 'can read the global manager dashboard' do
      is_expected.to be_able_to(:read, :global_manager_dashboard)
    end

    it 'can export global manager reports' do
      is_expected.to be_able_to(:export, :global_manager_report)
    end

    it 'can read all CCAs' do
      is_expected.to be_able_to(:read, cca)
    end
  end
end
