# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ability do
  subject(:ability) { described_class.new(user) }

  let(:cca)       { create(:cca) }
  let(:other_cca) { create(:cca) }
  let(:team_role_student) do
    TeamRole.find_or_create_by!(role_name: RoleTypeAcademic::STUDENT,
                                role_type: RoleTypeAcademic::STUDENT)
  end
  let(:team_role_lead) do
    TeamRole.find_or_create_by!(role_name: RoleTypeAcademic::ACADEMIC_LEAD,
                                role_type: RoleTypeAcademic::ACADEMIC_LEAD)
  end
  let(:team_role_finance) do
    TeamRole.find_or_create_by!(role_name: RoleTypeAcademic::FINANCE_OFFICER,
                                role_type: RoleTypeAcademic::FINANCE_OFFICER)
  end

  # ================================================================
  # Unauthenticated user
  # ================================================================
  describe 'unauthenticated user (nil)' do
    let(:user) { nil }

    it 'cannot do anything' do
      expect(subject).not_to be_able_to(:read, :global_purchases)
    end
  end

  # ================================================================
  # Authenticated user with no role / no CCA
  # ================================================================
  describe 'authenticated user with no role' do
    let(:user) { create(:user) }

    it 'can view global purchases' do
      expect(subject).to be_able_to(:read, :global_purchases)
    end

    it 'cannot read any specific CCA' do
      expect(subject).not_to be_able_to(:read, cca)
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
      purchase = Purchase.create!(requestor: user, cca: cca, supplier: create(:supplier),
                                  budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      expect(subject).to be_able_to(:read, purchase)
    end

    it 'can view own CCA members' do
      access = AcademicAccess.where(cca: cca).first
      expect(subject).to be_able_to(:read, access)
    end

    it 'cannot create purchase requests without finance training' do
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end
  end

  # ================================================================
  # Student — with finance training
  # ================================================================
  describe 'student (finance trained)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training')
    end

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)
      AssignedTraining.create!(user: user, training_module: finance_module, completed_at: Time.current,
                               marker_id: user.id, creator_id: user.id)
    end

    it 'can create purchase requests for own CCA' do
      expect(subject).to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end

    it 'cannot create purchase requests for another CCA' do
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: other_cca.id))
    end
  end

  # ================================================================
  # Student — finance trained, but no CCA membership
  # ================================================================
  describe 'student (finance trained, no CCA membership)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training')
    end

    before do
      AssignedTraining.create!(user: user, training_module: finance_module,
                               completed_at: Time.current,
                               marker_id: user.id, creator_id: user.id)
    end

    it 'cannot create a purchase at the class level' do
      expect(subject).not_to be_able_to(:create, Purchase)
    end

    it 'cannot create a purchase for any CCA' do
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: cca.id))
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: other_cca.id))
    end
  end

  # ================================================================
  # Student — Finance Officer
  # ================================================================
  describe 'student finance officer' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training')
    end

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_finance, assigned_by: user)
      AssignedTraining.create!(user: user, training_module: finance_module, completed_at: Time.current,
                               marker_id: user.id, creator_id: user.id)
    end

    it 'can view own CCA budget' do
      budget = create(:budget, cca: cca)
      expect(subject).to be_able_to(:read, budget)
    end

    it 'cannot view other CCA budget' do
      budget = create(:budget, cca: other_cca)
      expect(subject).not_to be_able_to(:read, budget)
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
      expect(subject).to be_able_to(:read, cca)
    end

    it 'cannot read unassigned CCA' do
      expect(subject).not_to be_able_to(:read, other_cca)
    end

    it 'can view assigned CCA budget' do
      budget = create(:budget, cca: cca)
      expect(subject).to be_able_to(:read, budget)
    end
  end

  # ================================================================
  # Academic Coordinator
  # ================================================================
  describe 'academic coordinator' do
    let(:user) { create(:user, :academic_coordinator, user_type: UserType::STAFF) }

    it 'can read all CCAs' do
      expect(subject).to be_able_to(:read, cca)
      expect(subject).to be_able_to(:read, other_cca)
    end

    it 'can read all purchases' do
      expect(subject).to be_able_to(:read, Purchase)
    end
  end

  # ================================================================
  # Safety Team
  # ================================================================
  describe 'safety team' do
    let(:user) { create(:user, :safety_team, user_type: UserType::STAFF) }

    it 'can view analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end

    it 'can mark training complete' do
      expect(subject).to be_able_to(:mark_complete, AssignedTraining)
    end
  end

  # ================================================================
  # Safety Coordinator
  # ================================================================
  describe 'safety coordinator' do
    let(:user) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }

    it 'can view analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end

    it 'can mark training complete' do
      expect(subject).to be_able_to(:mark_complete, AssignedTraining)
    end
  end

  # ================================================================
  # Finance Team
  # ================================================================
  describe 'finance team' do
    let(:user) { create(:user, :finance_team, user_type: UserType::STAFF) }

    it 'can manage budgets' do
      expect(subject).to be_able_to(:manage, Budget)
    end

    it 'can import suppliers via CSV' do
      expect(subject).to be_able_to(:import, Supplier)
    end

    it 'can view analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end
  end

  # ================================================================
  # Finance Coordinator
  # ================================================================
  describe 'finance coordinator' do
    let(:user) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }

    it 'can manage budgets' do
      expect(subject).to be_able_to(:manage, Budget)
    end

    it 'can import suppliers via CSV' do
      expect(subject).to be_able_to(:import, Supplier)
    end

    it 'can view analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end
  end

  # ================================================================
  # CCA Technician
  # ================================================================
  describe 'CCA technician' do
    let(:user) { create(:user, :cca_technician, user_type: UserType::STAFF) }

    # Commented due to change in requirements as requested by client
    # it 'can manage academic accesses' do
    #   expect(subject).to be_able_to(:manage, AcademicAccess)
    # end

    it 'can mark training completion' do
      expect(subject).to be_able_to(:mark_complete, AssignedTraining)
    end
  end

  # ================================================================
  # System Administrator
  # ================================================================
  describe 'system administrator' do
    let(:user) { create(:user, :system_admin, user_type: UserType::STAFF) }

    it 'can manage academic accesses' do
      expect(subject).to be_able_to(:manage, AcademicAccess)
    end

    it 'can assign roles to users' do
      expect(subject).to be_able_to(:assign_role, User)
    end

    it 'can manage training types' do
      expect(subject).to be_able_to(:manage, TrainingModule)
    end

    it 'can mark training complete' do
      expect(subject).to be_able_to(:mark_complete, AssignedTraining)
    end
  end

  # ================================================================
  # Global Manager (stretch goal)
  # ================================================================
  describe 'global manager' do
    let(:user) { create(:user, :global_manager, user_type: UserType::STAFF) }

    it 'can read the global manager dashboard' do
      expect(subject).to be_able_to(:read, :global_manager_dashboard)
    end

    it 'can export global manager reports' do
      expect(subject).to be_able_to(:export, :global_manager_report)
    end

    it 'can read all CCAs' do
      expect(subject).to be_able_to(:read, cca)
    end
  end

  # ================================================================
  # Safety — approval actions on purchases (T-15)
  # ================================================================
  describe 'safety coordinator approval actions' do
    let(:user) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
    let(:requestor) { create(:user, user_type: UserType::ACADEMIC) }
    let(:supplier) { create(:supplier) }

    let(:purchase_at_safety) do
      p = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier,
                           budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      p.submit!(user: requestor)
      p
    end

    let(:purchase_at_finance) do
      p = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier,
                           budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      p.submit!(user: requestor)
      p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: user, action: ReviewerAction::APPROVE)
      p
    end

    it 'can approve purchase at safety review' do
      expect(subject).to be_able_to(:approve, purchase_at_safety)
    end

    it 'can decline purchase at safety review' do
      expect(subject).to be_able_to(:decline, purchase_at_safety)
    end

    it 'can request more info at safety review' do
      expect(subject).to be_able_to(:request_more_info, purchase_at_safety)
    end

    it 'cannot approve purchase at finance review' do
      expect(subject).not_to be_able_to(:approve, purchase_at_finance)
    end
  end

  # ================================================================
  # Finance — approval actions on purchases (T-15)
  # ================================================================
  describe 'finance coordinator approval actions' do
    let(:user) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }
    let(:safety_user) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
    let(:requestor) { create(:user, user_type: UserType::ACADEMIC) }
    let(:supplier) { create(:supplier) }

    let(:purchase_at_finance) do
      p = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier,
                           budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      p.submit!(user: requestor)
      p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_user, action: ReviewerAction::APPROVE)
      p
    end

    let(:purchase_at_safety) do
      p = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier,
                           budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      p.submit!(user: requestor)
      p
    end

    it 'can approve purchase at finance review' do
      expect(subject).to be_able_to(:approve, purchase_at_finance)
    end

    it 'can decline purchase at finance review' do
      expect(subject).to be_able_to(:decline, purchase_at_finance)
    end

    it 'cannot approve purchase at safety review' do
      expect(subject).not_to be_able_to(:approve, purchase_at_safety)
    end
  end

  # ================================================================
  # Student — withdraw permission (T-15)
  # ================================================================
  describe 'student withdraw permission' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }
    let(:finance_module) do
      TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training')
    end
    let(:supplier) { create(:supplier) }
    let(:reviewer) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }

    before do
      AcademicAccess.create!(user: user, cca: cca, team_role: team_role_student, assigned_by: user)
      AssignedTraining.create!(user: user, training_module: finance_module, completed_at: Time.current,
                               marker_id: user.id, creator_id: user.id)
    end

    it 'can withdraw own purchase at safety review' do
      purchase = Purchase.create!(requestor: user, cca: cca, supplier: supplier,
                                  budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      purchase.submit!(user: user)
      expect(subject).to be_able_to(:withdraw, purchase)
    end

    it 'cannot withdraw another students purchase' do
      other_user = create(:user, user_type: UserType::ACADEMIC)
      purchase = Purchase.create!(requestor: other_user, cca: cca, supplier: supplier,
                                  budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      purchase.submit!(user: other_user)
      expect(subject).not_to be_able_to(:withdraw, purchase)
    end
  end

  # ================================================================
  # CCA Technician — ordering actions (T-15)
  # ================================================================
  describe 'CCA technician ordering actions' do
    let(:user) { create(:user, :cca_technician, user_type: UserType::STAFF) }
    let(:requestor) { create(:user, user_type: UserType::ACADEMIC) }
    let(:safety_user) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
    let(:finance_user) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }
    let(:supplier) { create(:supplier) }

    let(:purchase_at_approved) do
      p = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier,
                           budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      p.submit!(user: requestor)
      p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_user, action: ReviewerAction::APPROVE)
      p.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_user, action: ReviewerAction::APPROVE)
      p
    end

    let(:purchase_at_safety) do
      p = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier,
                           budget: create(:budget, cca: cca), brief_description: 'Test', purpose: 'Test')
      p.submit!(user: requestor)
      p
    end

    it 'can mark approved purchase as ordered' do
      expect(subject).to be_able_to(:mark_ordered, purchase_at_approved)
    end

    it 'can mark approved purchase as unable to order' do
      expect(subject).to be_able_to(:mark_unable_to_order, purchase_at_approved)
    end

    it 'cannot mark non-approved purchase as ordered' do
      expect(subject).not_to be_able_to(:mark_ordered, purchase_at_safety)
    end
  end
end
