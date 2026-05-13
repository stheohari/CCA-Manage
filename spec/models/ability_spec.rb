# frozen_string_literal: true

require 'rails_helper'

# Covers every can/cannot rule declared in app/models/ability.rb.
# Each role section ends with explicit "cannot" tests that stop roles
# from drifting into each others territory.
RSpec.describe Ability do
  subject(:ability) { described_class.new(user) }

  # ---- Shared fixtures --------------------------------------------
  let(:cca)       { create(:cca, title: 'Formula Student') }
  let(:other_cca) { create(:cca, title: 'Robotics Club') }
  let(:supplier)  { create(:supplier) }

  let(:team_role_student) do
    TeamRole.find_or_create_by!(role_name: 'Member',
                                role_type: RoleTypeAcademic::STUDENT)
  end
  let(:team_role_lead) do
    TeamRole.find_or_create_by!(role_name: 'Academic Lead',
                                role_type: RoleTypeAcademic::ACADEMIC_LEAD)
  end
  let(:team_role_finance_officer) do
    TeamRole.find_or_create_by!(role_name: 'Finance Officer',
                                role_type: RoleTypeAcademic::FINANCE_OFFICER)
  end
  let(:team_role_safety_officer) do
    TeamRole.find_or_create_by!(role_name: 'Safety Officer',
                                role_type: RoleTypeAcademic::SAFETY_OFFICER)
  end
  let(:team_role_project_lead) do
    TeamRole.find_or_create_by!(role_name: 'Project Lead',
                                role_type: RoleTypeAcademic::PROJECT_LEAD)
  end

  let(:finance_module) do
    TrainingModule.find_or_create_by!(training_type: TrainingType::FINANCE) do |m|
      m.description = 'Finance training module'
      m.title = 'Finance'
    end
  end

  # ---- Purchase helpers -------------------------------------------
  def build_purchase(requestor:, cca_override: nil)
    target_cca = cca_override || cca
    Purchase.create!(
      requestor: requestor, cca: target_cca, supplier: supplier,
      budget: create(:budget, cca: target_cca),
      brief_description: 'Test purchase', purpose: 'Testing'
    )
  end

  def submitted_purchase(requestor:, cca_override: nil)
    p = build_purchase(requestor: requestor, cca_override: cca_override)
    p.submit!(user: requestor)
    p
  end

  def at_finance_review(requestor:, cca_override: nil)
    p = submitted_purchase(requestor: requestor, cca_override: cca_override)
    reviewer = create(:user, :safety_team)
    p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW,
                     reviewer: reviewer, action: ReviewerAction::APPROVE)
    p
  end

  def at_order_approved(requestor:, cca_override: nil)
    p = at_finance_review(requestor: requestor, cca_override: cca_override)
    reviewer = create(:user, :finance_team)
    p.transition_to!(next_stage: Stage::ORDER_APPROVED,
                     reviewer: reviewer, action: ReviewerAction::APPROVE)
    p
  end

  # =================================================================
  # Unauthenticated user
  # =================================================================
  describe 'unauthenticated user (nil)' do
    let(:user) { nil }

    it 'cannot read global purchases' do
      expect(subject).not_to be_able_to(:read, :global_purchases)
    end

    it 'cannot read any Purchase' do
      expect(subject).not_to be_able_to(:read, Purchase.new)
    end

    it 'cannot read any Cca' do
      expect(subject).not_to be_able_to(:read, cca)
    end
  end

  # =================================================================
  # Baseline: any authenticated user
  # =================================================================
  describe 'authenticated user with no role' do
    let(:user) { create(:user) }

    it 'can read global purchases' do
      expect(subject).to be_able_to(:read, :global_purchases)
    end

    it 'has no class-level :read rule on Notification' do
      expect(subject).not_to be_able_to(:read, Notification)
    end

    it 'has no class-level :update rule on Notification' do
      expect(subject).not_to be_able_to(:update, Notification)
    end

    it 'cannot read an arbitrary Notification instance' do
      notification = Notification.create!(title: 'X', message: 'Y', priority: Priority::NOT_URGENT)
      expect(subject).not_to be_able_to(:read, notification)
    end

    it 'cannot read CCAs they are not attached to' do
      expect(subject).not_to be_able_to(:read, cca)
    end

    it 'cannot create purchases' do
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end

    it 'cannot approve any purchase' do
      p = submitted_purchase(requestor: create(:user))
      expect(subject).not_to be_able_to(:approve, p)
    end
  end

  # =================================================================
  # Student (no finance training)
  # =================================================================
  describe 'student without finance training' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
    end

    it 'can read purchases in their own CCA' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      purchase = build_purchase(requestor: other)
      expect(subject).to be_able_to(:read, purchase)
    end

    it 'cannot read purchases in a CCA they are not in' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: other_cca,
                             team_role: team_role_student,
                             assigned_by_id: other.id)
      purchase = build_purchase(requestor: other, cca_override: other_cca)
      expect(subject).not_to be_able_to(:read, purchase)
    end

    it 'can read their own CCA' do
      expect(subject).to be_able_to(:read, cca)
    end

    it 'cannot read other CCAs' do
      expect(subject).not_to be_able_to(:read, other_cca)
    end

    it 'can read AcademicAccess records for their own CCA' do
      access = AcademicAccess.where(user: user, cca: cca).first
      expect(subject).to be_able_to(:read, access)
    end

    it 'cannot create a purchase (no finance training)' do
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end

    it 'cannot update their own purchase (no finance training)' do
      purchase = build_purchase(requestor: user)
      expect(subject).not_to be_able_to(:update, purchase)
    end

    it 'cannot withdraw their own purchase (no finance training)' do
      purchase = submitted_purchase(requestor: user)
      expect(subject).not_to be_able_to(:withdraw, purchase)
    end

    it 'cannot approve any purchase' do
      purchase = submitted_purchase(requestor: user)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot mark a purchase as ordered' do
      purchase = at_order_approved(requestor: user)
      expect(subject).not_to be_able_to(:mark_ordered, purchase)
    end
  end

  # =================================================================
  # Student (finance trained)
  # =================================================================
  describe 'student with finance training' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      create(:assigned_training, :completed,
             user: user, training_module: finance_module)
    end

    it 'can create a purchase for their own CCA' do
      expect(subject).to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end

    it 'cannot create a purchase for another CCA' do
      expect(subject).not_to be_able_to(:create,
                                        Purchase.new(cca_id: other_cca.id))
    end

    it 'can read their own purchase' do
      purchase = build_purchase(requestor: user)
      expect(subject).to be_able_to(:read, purchase)
    end

    it 'can update their own purchase while in an editable stage' do
      purchase = submitted_purchase(requestor: user)
      expect(subject).to be_able_to(:update, purchase)
    end

    it 'cannot update their own purchase once it has been ordered' do
      purchase = at_order_approved(requestor: user)
      tech = create(:user, :cca_technician)
      purchase.mark_ordered!(user: tech)
      expect(subject).not_to be_able_to(:update, purchase.reload)
    end

    it 'cannot update another students purchase in the same CCA' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      create(:assigned_training, :completed,
             user: other, training_module: finance_module)
      purchase = submitted_purchase(requestor: other)
      expect(subject).not_to be_able_to(:update, purchase)
    end

    it 'can withdraw their own purchase while it is withdrawable' do
      purchase = submitted_purchase(requestor: user)
      expect(subject).to be_able_to(:withdraw, purchase)
    end

    it 'cannot withdraw another students purchase' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      create(:assigned_training, :completed,
             user: other, training_module: finance_module)
      purchase = submitted_purchase(requestor: other)
      expect(subject).not_to be_able_to(:withdraw, purchase)
    end

    it 'cannot approve any purchase' do
      purchase = submitted_purchase(requestor: user)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot decline any purchase' do
      purchase = submitted_purchase(requestor: user)
      expect(subject).not_to be_able_to(:decline, purchase)
    end

    it 'cannot takeover purchases without an elevated role' do
      purchase = submitted_purchase(requestor: user)
      expect(subject).not_to be_able_to(:takeover, purchase)
    end
  end

  # =================================================================
  # Student - finance trained, but no CCA membership
  # =================================================================
  describe 'student (finance trained, no CCA membership)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      create(:assigned_training, :completed,
             user: user, training_module: finance_module)
    end

    it 'cannot create a purchase at the class level' do
      expect(subject).not_to be_able_to(:create, Purchase)
    end

    it 'cannot create a purchase for any CCA' do
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: cca.id))
      expect(subject).not_to be_able_to(:create, Purchase.new(cca_id: other_cca.id))
    end
  end

  # =================================================================
  # Student Finance Officer - budget view and takeover
  # =================================================================
  describe 'student with Finance Officer role (finance trained)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_finance_officer,
                             assigned_by_id: user.id)
      create(:assigned_training, :completed,
             user: user, training_module: finance_module)
    end

    it 'can view their own CCA budget' do
      budget = create(:budget, cca: cca)
      expect(subject).to be_able_to(:read, budget)
    end

    it 'cannot view another CCA budget' do
      budget = create(:budget, cca: other_cca)
      expect(subject).not_to be_able_to(:read, budget)
    end

    it 'can takeover purchases in their own CCA' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      purchase = submitted_purchase(requestor: other)
      expect(subject).to be_able_to(:takeover, purchase)
    end

    it 'cannot takeover purchases in other CCAs' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: other_cca,
                             team_role: team_role_student,
                             assigned_by_id: other.id)
      purchase = submitted_purchase(requestor: other, cca_override: other_cca)
      expect(subject).not_to be_able_to(:takeover, purchase)
    end

    it 'cannot takeover purchases in a CCA where they are only a plain student' do
      AcademicAccess.create!(user: user, cca: other_cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: other_cca,
                             team_role: team_role_student,
                             assigned_by_id: other.id)
      purchase = submitted_purchase(requestor: other, cca_override: other_cca)
      expect(subject).not_to be_able_to(:takeover, purchase)
    end
  end

  describe 'student with Safety Officer role (finance trained)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_safety_officer,
                             assigned_by_id: user.id)
      create(:assigned_training, :completed,
             user: user, training_module: finance_module)
    end

    it 'can takeover purchases in their own CCA' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      purchase = submitted_purchase(requestor: other)
      expect(subject).to be_able_to(:takeover, purchase)
    end
  end

  describe 'student with Project Lead role (finance trained)' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_project_lead,
                             assigned_by_id: user.id)
      create(:assigned_training, :completed,
             user: user, training_module: finance_module)
    end

    it 'can takeover purchases in their own CCA' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      purchase = submitted_purchase(requestor: other)
      expect(subject).to be_able_to(:takeover, purchase)
    end
  end

  describe 'student with elevated role but no finance training' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_finance_officer,
                             assigned_by_id: user.id)
      # deliberately no AssignedTraining
    end

    it 'cannot takeover purchases (finance_trained gate)' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      purchase = submitted_purchase(requestor: other)
      expect(subject).not_to be_able_to(:takeover, purchase)
    end
  end

  # =================================================================
  # Academic Lead
  # =================================================================
  describe 'academic lead' do
    let(:user) { create(:user, user_type: UserType::ACADEMIC) }

    before do
      AcademicAccess.create!(user: user, cca: cca,
                             team_role: team_role_lead,
                             assigned_by_id: user.id)
    end

    it 'can read led CCA' do
      expect(subject).to be_able_to(:read, cca)
    end

    it 'cannot read CCAs they do not lead' do
      expect(subject).not_to be_able_to(:read, other_cca)
    end

    it 'can read AcademicAccess records for led CCA' do
      access = AcademicAccess.where(user: user, cca: cca).first
      expect(subject).to be_able_to(:read, access)
    end

    it 'can read purchases in led CCA' do
      student = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: student, cca: cca,
                             team_role: team_role_student,
                             assigned_by_id: user.id)
      purchase = build_purchase(requestor: student)
      expect(subject).to be_able_to(:read, purchase)
    end

    it 'cannot read purchases in CCAs they do not lead' do
      other = create(:user, user_type: UserType::ACADEMIC)
      AcademicAccess.create!(user: other, cca: other_cca,
                             team_role: team_role_student,
                             assigned_by_id: other.id)
      purchase = build_purchase(requestor: other, cca_override: other_cca)
      expect(subject).not_to be_able_to(:read, purchase)
    end

    it 'can read led CCA budget' do
      budget = create(:budget, cca: cca)
      expect(subject).to be_able_to(:read, budget)
    end

    it 'cannot read other CCA budget' do
      budget = create(:budget, cca: other_cca)
      expect(subject).not_to be_able_to(:read, budget)
    end

    it 'cannot approve purchases' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = submitted_purchase(requestor: student)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot manage academic access' do
      expect(subject).not_to be_able_to(:manage,
                                        AcademicAccess.new(cca_id: cca.id))
    end
  end

  # =================================================================
  # Academic Coordinator
  # =================================================================
  describe 'academic coordinator' do
    let(:user) { create(:user, :academic_coordinator) }

    it 'can read any CCA' do
      expect(subject).to be_able_to(:read, cca)
      expect(subject).to be_able_to(:read, other_cca)
    end

    it 'can read any AcademicAccess' do
      expect(subject).to be_able_to(:read, AcademicAccess)
    end

    it 'can read any Purchase' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = build_purchase(requestor: student, cca_override: other_cca)
      expect(subject).to be_able_to(:read, purchase)
    end

    it 'can read any Budget' do
      budget = create(:budget, cca: other_cca)
      expect(subject).to be_able_to(:read, budget)
    end

    it 'cannot approve a purchase' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = submitted_purchase(requestor: student)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot update a budget' do
      expect(subject).not_to be_able_to(:update, create(:budget, cca: cca))
    end

    it 'cannot mark a purchase as ordered' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = at_order_approved(requestor: student)
      expect(subject).not_to be_able_to(:mark_ordered, purchase)
    end
  end

  # =================================================================
  # Safety Team / Safety Coordinator (share safety_permissions)
  # =================================================================
  shared_examples 'a safety reviewer' do
    let(:student) { create(:user, user_type: UserType::ACADEMIC) }

    it 'can read any CCA' do
      expect(subject).to be_able_to(:read, cca)
    end

    it 'can read any Purchase' do
      expect(subject).to be_able_to(:read, Purchase)
    end

    it 'can read any Supplier' do
      expect(subject).to be_able_to(:read, supplier)
    end

    it 'can read the analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end

    it 'can read the audit trail' do
      expect(subject).to be_able_to(:read, :audit_trail)
    end

    it 'can mark AssignedTraining complete' do
      expect(subject).to be_able_to(:mark_complete, AssignedTraining)
    end

    context 'reviewing at the safety stage' do
      let(:purchase) { submitted_purchase(requestor: student) }

      it { expect(subject).to be_able_to(:approve,           purchase) }
      it { expect(subject).to be_able_to(:decline,           purchase) }
      it { expect(subject).to be_able_to(:request_more_info, purchase) }
      it { expect(subject).to be_able_to(:send_back,         purchase) }
      it { expect(subject).to be_able_to(:escalate,          purchase) }
    end

    context 'attempting the same actions at the finance stage' do
      let(:purchase) { at_finance_review(requestor: student) }

      it { expect(subject).not_to be_able_to(:approve,           purchase) }
      it { expect(subject).not_to be_able_to(:decline,           purchase) }
      it { expect(subject).not_to be_able_to(:request_more_info, purchase) }
      it { expect(subject).not_to be_able_to(:send_back,         purchase) }
      it { expect(subject).not_to be_able_to(:escalate,          purchase) }
    end

    context 'actions outside safety scope' do
      it 'cannot update a budget' do
        expect(subject).not_to be_able_to(:update, create(:budget, cca: cca))
      end

      it 'cannot import suppliers' do
        expect(subject).not_to be_able_to(:import, Supplier)
      end

      it 'cannot mark a purchase as ordered' do
        purchase = at_order_approved(requestor: student)
        expect(subject).not_to be_able_to(:mark_ordered, purchase)
      end

      it 'cannot manage academic access' do
        expect(subject).not_to be_able_to(:manage,
                                          AcademicAccess.new(cca_id: cca.id))
      end
    end
  end

  describe 'safety team' do
    let(:user) { create(:user, :safety_team) }
    include_examples 'a safety reviewer'
  end

  describe 'safety coordinator' do
    let(:user) { create(:user, :safety_coordinator) }
    include_examples 'a safety reviewer'
  end

  # =================================================================
  # Finance Team / Finance Coordinator (share finance_permissions)
  # =================================================================
  shared_examples 'a finance reviewer' do
    let(:student) { create(:user, user_type: UserType::ACADEMIC) }

    it 'can read any CCA' do
      expect(subject).to be_able_to(:read, cca)
    end

    it 'can read any Budget' do
      expect(subject).to be_able_to(:read, create(:budget, cca: other_cca))
    end

    it 'can manage budgets' do
      expect(subject).to be_able_to(:manage, Budget)
    end

    it 'can manage cca_budget' do
      expect(subject).to be_able_to(:manage, :cca_budget)
    end

    it 'can import suppliers' do
      expect(subject).to be_able_to(:import, Supplier)
    end

    it 'can read the analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end

    it 'can read the audit trail' do
      expect(subject).to be_able_to(:read, :audit_trail)
    end

    context 'reviewing at the finance stage' do
      let(:purchase) { at_finance_review(requestor: student) }

      it { expect(subject).to be_able_to(:approve,           purchase) }
      it { expect(subject).to be_able_to(:decline,           purchase) }
      it { expect(subject).to be_able_to(:request_more_info, purchase) }
      it { expect(subject).to be_able_to(:send_back,         purchase) }
      it { expect(subject).to be_able_to(:escalate,          purchase) }
    end

    context 'attempting the same actions at the safety stage' do
      let(:purchase) { submitted_purchase(requestor: student) }

      it { expect(subject).not_to be_able_to(:approve,           purchase) }
      it { expect(subject).not_to be_able_to(:decline,           purchase) }
      it { expect(subject).not_to be_able_to(:request_more_info, purchase) }
      it { expect(subject).not_to be_able_to(:send_back,         purchase) }
      it { expect(subject).not_to be_able_to(:escalate,          purchase) }
    end

    context 'actions outside finance scope' do
      it 'cannot mark a purchase as ordered' do
        purchase = at_order_approved(requestor: student)
        expect(subject).not_to be_able_to(:mark_ordered, purchase)
      end

      it 'cannot manage academic access' do
        expect(subject).not_to be_able_to(:manage,
                                          AcademicAccess.new(cca_id: cca.id))
      end

      it 'cannot assign roles' do
        expect(subject).not_to be_able_to(:assign_role, User)
      end
    end
  end

  describe 'finance team' do
    let(:user) { create(:user, :finance_team) }
    include_examples 'a finance reviewer'
  end

  describe 'finance coordinator' do
    let(:user) { create(:user, :finance_coordinator) }
    include_examples 'a finance reviewer'
  end

  # =================================================================
  # CCA Technician
  # =================================================================
  describe 'CCA technician' do
    let(:user) { create(:user, :cca_technician) }
    let(:student) { create(:user, user_type: UserType::ACADEMIC) }

    it 'can read any CCA' do
      expect(subject).to be_able_to(:read, cca)
    end

    it 'can read any Purchase' do
      expect(subject).to be_able_to(:read, Purchase)
    end

    it 'can read any Supplier' do
      expect(subject).to be_able_to(:read, supplier)
    end

    it 'can read the analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end

    it 'can read the audit trail' do
      expect(subject).to be_able_to(:read, :audit_trail)
    end

    it 'can mark AssignedTraining complete' do
      expect(subject).to be_able_to(:mark_complete, AssignedTraining)
    end

    it 'can mark an order_approved purchase as ordered' do
      purchase = at_order_approved(requestor: student)
      expect(subject).to be_able_to(:mark_ordered, purchase)
    end

    it 'can mark an order_approved purchase as unable_to_order' do
      purchase = at_order_approved(requestor: student)
      expect(subject).to be_able_to(:mark_unable_to_order, purchase)
    end

    it 'can decline an order_approved purchase' do
      purchase = at_order_approved(requestor: student)
      expect(subject).to be_able_to(:decline, purchase)
    end

    it 'cannot decline a purchase at safety review' do
      purchase = submitted_purchase(requestor: student)
      expect(subject).not_to be_able_to(:decline, purchase)
    end

    it 'cannot mark a safety-stage purchase as ordered' do
      purchase = submitted_purchase(requestor: student)
      expect(subject).not_to be_able_to(:mark_ordered, purchase)
    end

    it 'cannot mark a finance-stage purchase as ordered' do
      purchase = at_finance_review(requestor: student)
      expect(subject).not_to be_able_to(:mark_ordered, purchase)
    end

    it 'cannot approve a purchase at the safety stage' do
      purchase = submitted_purchase(requestor: student)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot approve a purchase at the finance stage' do
      purchase = at_finance_review(requestor: student)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot update a budget' do
      expect(subject).not_to be_able_to(:update, create(:budget, cca: cca))
    end

    it 'cannot manage academic access' do
      expect(subject).not_to be_able_to(:manage,
                                        AcademicAccess.new(cca_id: cca.id))
    end
  end

  # =================================================================
  # System Administrator
  # =================================================================
  describe 'system administrator' do
    let(:user) { create(:user, :system_admin) }

    it 'can manage AcademicAccess' do
      expect(subject).to be_able_to(:manage, AcademicAccess)
    end

    it 'can assign roles to users' do
      expect(subject).to be_able_to(:assign_role, User)
    end

    it 'can manage TrainingModule' do
      expect(subject).to be_able_to(:manage, TrainingModule)
    end

    it 'can mark AssignedTraining complete' do
      expect(subject).to be_able_to(:mark_complete, AssignedTraining)
    end

    it 'can read any Cca' do
      expect(subject).to be_able_to(:read, cca)
    end

    it 'can read any Purchase' do
      expect(subject).to be_able_to(:read, Purchase)
    end

    it 'can read any User' do
      expect(subject).to be_able_to(:read, User)
    end

    it 'can read any Supplier' do
      expect(subject).to be_able_to(:read, supplier)
    end

    it 'can read the audit trail' do
      expect(subject).to be_able_to(:read, :audit_trail)
    end

    it 'cannot approve a purchase' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = submitted_purchase(requestor: student)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot mark a purchase as ordered' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = at_order_approved(requestor: student)
      expect(subject).not_to be_able_to(:mark_ordered, purchase)
    end

    it 'cannot update a budget (no finance perms)' do
      expect(subject).not_to be_able_to(:update, create(:budget, cca: cca))
    end
  end

  # =================================================================
  # Global Manager (stretch goal, currently mirrors coordinator)
  # =================================================================
  describe 'global manager' do
    let(:user) { create(:user, :global_manager) }

    it 'can read the global manager dashboard' do
      expect(subject).to be_able_to(:read, :global_manager_dashboard)
    end

    it 'can export the global manager report' do
      expect(subject).to be_able_to(:export, :global_manager_report)
    end

    it 'can read any Cca' do
      expect(subject).to be_able_to(:read, cca)
    end

    it 'can read any Purchase' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = build_purchase(requestor: student, cca_override: other_cca)
      expect(subject).to be_able_to(:read, purchase)
    end

    it 'can read any Budget' do
      expect(subject).to be_able_to(:read, create(:budget, cca: other_cca))
    end

    it 'can read :cca_budget' do
      expect(subject).to be_able_to(:read, :cca_budget)
    end

    it 'cannot approve a purchase' do
      student = create(:user, user_type: UserType::ACADEMIC)
      purchase = submitted_purchase(requestor: student)
      expect(subject).not_to be_able_to(:approve, purchase)
    end

    it 'cannot update a budget' do
      expect(subject).not_to be_able_to(:update, create(:budget, cca: cca))
    end
  end

  describe ':create on Purchase requires finance training' do
    let(:cca) { create(:cca) }
    let(:student) do
      u = create(:user, user_type: UserType::ACADEMIC)
      team_role = TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
      AcademicAccess.create!(user: u, cca: cca, team_role: team_role, assigned_by: u)
      u
    end

    it 'denies :create when the student has no finance training' do
      ability = Ability.new(student)
      expect(ability.can?(:create, Purchase)).to be(false)
    end

    it 'allows :create once finance training is completed' do
      finance = TrainingModule.find_or_create_by!(
        title: 'Finance', training_type: TrainingType::FINANCE, description: 'Finance training'
      )
      AssignedTraining.create!(
        user: student, training_module: finance,
        creator: student, marker: student, completed_at: Time.current
      )
      ability = Ability.new(student.reload)
      expect(ability.can?(:create, Purchase)).to be(true)
    end
  end
end
