# frozen_string_literal: true

require 'rails_helper'

# These specs verify the CanCanCan permissions defined in Ability (T-05).
# To run: bundle exec rspec spec/models/ability_spec.rb

RSpec.describe Ability, type: :model do
  subject(:ability) { Ability.new(user) }

  let(:cca)       { create(:cca) }
  let(:other_cca) { create(:cca) }

  # Ensure required TeamRole records exist (FK constraint on academic_accesses)
  before do
    %w[member finance_officer safety_officer project_lead].each do |role|
      TeamRole.find_or_create_by!(role_name: role) { |r| r.role_type = 'student' }
    end
    TeamRole.find_or_create_by!(role_name: 'academic_lead') { |r| r.role_type = 'academic' }
  end

  # --- Test helpers ---

  def create_student(cca:, role: 'member', finance_trained: false)
    user = create(:user, :student)
    Membership.create!(user_id: user.id, cca_id: cca.id, role_name_id: role == 'member' ? nil : role)
    if finance_trained
      mod = TrainingModule.find_or_create_by!(title: 'Finance') { |m| m.description = 'Finance training' }
      AssignedTraining.create!(training_id: mod.id, user_id: user.id, completed_at: Time.current)
    end
    user
  end

  def create_academic_lead(ccas:)
    user = create(:user, :academic_lead)
    ccas.each do |c|
      AcademicAccess.create!(user_id: user.id, cca_id: c.id, role_name_id: 'academic_lead')
    end
    user
  end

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

    it 'can read own notifications' do
      notification = create(:notification)
      UserNotification.create!(receiver_id: user.id, notification_id: notification.id)
      is_expected.to be_able_to(:read, notification)
    end

    it 'cannot read other users notifications' do
      other_user = create(:user)
      notification = create(:notification)
      UserNotification.create!(receiver_id: other_user.id, notification_id: notification.id)
      is_expected.not_to be_able_to(:read, notification)
    end
  end

  # ================================================================
  # Student — base permissions
  # ================================================================
  describe 'student (no finance training)' do
    let(:user) { create_student(cca: cca, finance_trained: false) }

    it 'can read own CCA purchases' do
      purchase = create(:purchase, cca_id: cca.id)
      is_expected.to be_able_to(:read, purchase)
    end

    it 'cannot read other CCA full purchases' do
      purchase = create(:purchase, cca_id: other_cca.id)
      is_expected.not_to be_able_to(:read, purchase)
    end

    it 'can view own CCA members' do
      access = AcademicAccess.create!(user_id: user.id, cca_id: cca.id, role_name_id: 'member')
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
    let(:user) { create_student(cca: cca, finance_trained: true) }

    it 'can create purchase requests for own CCA' do
      is_expected.to be_able_to(:create, Purchase.new(cca_id: cca.id))
    end

    it 'cannot create purchase requests for another CCA' do
      is_expected.not_to be_able_to(:create, Purchase.new(cca_id: other_cca.id))
    end

    it 'can edit own request before ordered' do
      purchase = create(:purchase, requestor_id: user.id, cca_id: cca.id, status: 'safety_review')
      is_expected.to be_able_to(:update, purchase)
    end

    it 'cannot edit own request after ordered' do
      purchase = create(:purchase, requestor_id: user.id, cca_id: cca.id, status: 'ordered')
      is_expected.not_to be_able_to(:update, purchase)
    end

    it 'can withdraw own request before ordered' do
      purchase = create(:purchase, requestor_id: user.id, cca_id: cca.id, status: 'finance_review')
      is_expected.to be_able_to(:withdraw, purchase)
    end
  end

  # ================================================================
  # Student — Finance Officer
  # ================================================================
  describe 'student finance officer' do
    let(:user) { create_student(cca: cca, role: 'finance_officer', finance_trained: true) }

    it 'can view own CCA budget' do
      budget = create(:budget, cca_id: cca.id)
      is_expected.to be_able_to(:read, budget)
    end

    it 'cannot view other CCA budget' do
      budget = create(:budget, cca_id: other_cca.id)
      is_expected.not_to be_able_to(:read, budget)
    end

    it 'can take over another students request in same CCA' do
      purchase = create(:purchase, cca_id: cca.id)
      is_expected.to be_able_to(:takeover, purchase)
    end
  end

  # ================================================================
  # Academic Lead
  # ================================================================
  describe 'academic lead' do
    let(:user) { create_academic_lead(ccas: [cca]) }

    it 'can read assigned CCA purchases' do
      purchase = create(:purchase, cca_id: cca.id)
      is_expected.to be_able_to(:read, purchase)
    end

    it 'cannot read unassigned CCA purchases' do
      purchase = create(:purchase, cca_id: other_cca.id)
      is_expected.not_to be_able_to(:read, purchase)
    end

    it 'can view assigned CCA budget' do
      budget = create(:budget, cca_id: cca.id)
      is_expected.to be_able_to(:read, budget)
    end

    it 'has no approval abilities' do
      purchase = create(:purchase, cca_id: cca.id, status: 'safety_review')
      is_expected.not_to be_able_to(:approve, purchase)
    end
  end

  # ================================================================
  # Academic Coordinator
  # ================================================================
  describe 'academic coordinator' do
    let(:user) { create(:user, :academic_coordinator) }

    it 'can read all CCAs' do
      is_expected.to be_able_to(:read, cca)
      is_expected.to be_able_to(:read, other_cca)
    end

    it 'can read all purchase requests' do
      is_expected.to be_able_to(:read, create(:purchase, cca_id: cca.id))
    end

    it 'has no approval abilities' do
      purchase = create(:purchase, cca_id: cca.id, status: 'safety_review')
      is_expected.not_to be_able_to(:approve, purchase)
    end
  end

  # ================================================================
  # Safety Coordinator
  # ================================================================
  describe 'safety coordinator' do
    let(:user) { create(:user, :safety_coordinator) }

    it 'can approve requests at safety review stage' do
      purchase = create(:purchase, status: 'safety_review')
      is_expected.to be_able_to(:approve, purchase)
    end

    it 'cannot approve requests at finance review stage' do
      purchase = create(:purchase, status: 'finance_review')
      is_expected.not_to be_able_to(:approve, purchase)
    end

    it 'can decline requests at safety review stage' do
      purchase = create(:purchase, status: 'safety_review')
      is_expected.to be_able_to(:decline, purchase)
    end

    it 'can request more info at safety stage' do
      purchase = create(:purchase, status: 'safety_review')
      is_expected.to be_able_to(:request_more_info, purchase)
    end

    it 'can mark safety training' do
      is_expected.to be_able_to(:mark_safety_training, AssignedTraining.new)
    end

    it 'can view analytics dashboard' do
      is_expected.to be_able_to(:read, :analytics_dashboard)
    end
  end

  # ================================================================
  # Finance Coordinator
  # ================================================================
  describe 'finance coordinator' do
    let(:user) { create(:user, :finance_coordinator) }

    it 'can approve requests at finance review stage' do
      purchase = create(:purchase, status: 'finance_review')
      is_expected.to be_able_to(:approve, purchase)
    end

    it 'cannot approve requests at safety review stage' do
      purchase = create(:purchase, status: 'safety_review')
      is_expected.not_to be_able_to(:approve, purchase)
    end

    it 'can manage budget codes without coordinator approval' do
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
    let(:user) { create(:user, :cca_technician) }

    it 'can mark approved requests as ordered' do
      purchase = create(:purchase, status: 'approved')
      is_expected.to be_able_to(:mark_ordered, purchase)
    end

    it 'can mark approved requests as unable to order' do
      purchase = create(:purchase, status: 'approved')
      is_expected.to be_able_to(:mark_unable_to_order, purchase)
    end

    it 'cannot mark non-approved requests as ordered' do
      purchase = create(:purchase, status: 'safety_review')
      is_expected.not_to be_able_to(:mark_ordered, purchase)
    end

    it 'can manage memberships' do
      is_expected.to be_able_to(:manage, AcademicAccess)
    end

    it 'can mark training completion' do
      is_expected.to be_able_to(:mark_finance_training, AssignedTraining.new)
      is_expected.to be_able_to(:mark_safety_training, AssignedTraining.new)
    end
  end

  # ================================================================
  # System Administrator
  # ================================================================
  describe 'system administrator' do
    let(:user) { create(:user, :system_admin) }

    it 'can manage memberships' do
      is_expected.to be_able_to(:manage, AcademicAccess)
    end

    it 'can assign roles to users' do
      is_expected.to be_able_to(:assign_role, User)
    end

    it 'can manage training types' do
      is_expected.to be_able_to(:manage, TrainingModule)
    end

    it 'can mark finance training' do
      is_expected.to be_able_to(:mark_finance_training, AssignedTraining.new)
    end

    it 'has no approval abilities' do
      purchase = create(:purchase, status: 'safety_review')
      is_expected.not_to be_able_to(:approve, purchase)
    end
  end

  # ================================================================
  # Global Manager (stretch goal)
  # ================================================================
  describe 'global manager' do
    let(:user) { create(:user, :global_manager) }

    it 'can read the global manager dashboard' do
      is_expected.to be_able_to(:read, :global_manager_dashboard)
    end

    it 'can export global manager reports' do
      is_expected.to be_able_to(:export, :global_manager_report)
    end

    it 'can read all CCAs and purchases' do
      is_expected.to be_able_to(:read, cca)
      is_expected.to be_able_to(:read, create(:purchase, cca_id: cca.id))
    end

    it 'cannot approve anything' do
      purchase = create(:purchase, status: 'safety_review')
      is_expected.not_to be_able_to(:approve, purchase)
    end
  end
end
