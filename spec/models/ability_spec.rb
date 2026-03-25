# frozen_string_literal: true

require 'rails_helper'

# These specs verify the CanCanCan permissions defined in Ability (T-05).
#
# IMPORTANT: These tests depend on models (T-02/T-03) and factories (T-07)
# that do not exist yet. All examples are marked pending until those are merged.
# Once models and factories are available, remove the `pending` call below.
#
# To run: bundle exec rspec spec/models/ability_spec.rb

RSpec.describe Ability, type: :model do
  # Remove this line once User, Cca, PurchaseRequest, etc. models and factories exist
  subject(:ability) { Ability.new(user) }

  before { skip 'Waiting for models (T-02/T-03) and factories (T-07)' }

  # ------------------------------------------------------------------
  # Helpers — replace with factory_bot factories once T-07 seeds exist
  # ------------------------------------------------------------------
  let(:cca)       { create(:cca) }
  let(:other_cca) { create(:cca) }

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

    it 'can read own notifications' do
      notification = create(:notification, user: user)
      expect(subject).to be_able_to(:read, notification)
    end

    it 'cannot read other users notifications' do
      other_notification = create(:notification, user: create(:user))
      expect(subject).not_to be_able_to(:read, other_notification)
    end
  end

  # ================================================================
  # Student — base permissions
  # ================================================================
  describe 'student (no finance training)' do
    let(:user) { create(:user, :student, cca: cca, finance_trained: false) }

    it 'can read own CCA purchases' do
      request = create(:purchase_request, cca: cca)
      expect(subject).to be_able_to(:read, request)
    end

    it 'cannot read other CCA full purchases' do
      request = create(:purchase_request, cca: other_cca)
      expect(subject).not_to be_able_to(:read, request)
    end

    it 'can view own CCA members' do
      academic_access = create(:academic_access, cca: cca)
      expect(subject).to be_able_to(:read, academic_access)
    end

    it 'cannot create purchase requests without finance training' do
      expect(subject).not_to be_able_to(:create, PurchaseRequest.new(cca: cca))
    end
  end

  # ================================================================
  # Student — with finance training
  # ================================================================
  describe 'student (finance trained)' do
    let(:user) { create(:user, :student, cca: cca, finance_trained: true) }

    it 'can create purchase requests for own CCA' do
      expect(subject).to be_able_to(:create, PurchaseRequest.new(cca_id: cca.id))
    end

    it 'cannot create purchase requests for another CCA' do
      expect(subject).not_to be_able_to(:create, PurchaseRequest.new(cca_id: other_cca.id))
    end

    it 'can edit own request before ordered' do
      request = create(:purchase_request, requestor: user, cca: cca, status: :safety_review)
      expect(subject).to be_able_to(:update, request)
    end

    it 'cannot edit own request after ordered' do
      request = create(:purchase_request, requestor: user, cca: cca, status: :ordered)
      expect(subject).not_to be_able_to(:update, request)
    end

    it 'can withdraw own request before ordered' do
      request = create(:purchase_request, requestor: user, cca: cca, status: :finance_review)
      expect(subject).to be_able_to(:withdraw, request)
    end
  end

  # ================================================================
  # Student — Finance Officer
  # ================================================================
  describe 'student finance officer' do
    let(:user) do
      create(:user, :student, cca: cca, cca_role: 'finance_officer', finance_trained: true)
    end

    it 'can view own CCA budget' do
      budget_code = create(:budget_code, cca: cca)
      expect(subject).to be_able_to(:read, budget_code)
    end

    it 'cannot view other CCA budget' do
      budget_code = create(:budget_code, cca: other_cca)
      expect(subject).not_to be_able_to(:read, budget_code)
    end

    it 'can take over another students request in same CCA' do
      request = create(:purchase_request, cca: cca)
      expect(subject).to be_able_to(:takeover, request)
    end
  end

  # ================================================================
  # Academic Lead
  # ================================================================
  describe 'academic lead' do
    let(:user) { create(:user, :academic_lead, led_ccas: [cca]) }

    it 'can read assigned CCA purchases' do
      request = create(:purchase_request, cca: cca)
      expect(subject).to be_able_to(:read, request)
    end

    it 'cannot read unassigned CCA purchases' do
      request = create(:purchase_request, cca: other_cca)
      expect(subject).not_to be_able_to(:read, request)
    end

    it 'can view assigned CCA budget' do
      budget_code = create(:budget_code, cca: cca)
      expect(subject).to be_able_to(:read, budget_code)
    end

    it 'has no approval abilities' do
      request = create(:purchase_request, cca: cca, status: :safety_review)
      expect(subject).not_to be_able_to(:approve, request)
    end
  end

  # ================================================================
  # Academic Coordinator
  # ================================================================
  describe 'academic coordinator' do
    let(:user) { create(:user, :academic_coordinator) }

    it 'can read all CCAs' do
      expect(subject).to be_able_to(:read, cca)
      expect(subject).to be_able_to(:read, other_cca)
    end

    it 'can read all purchase requests' do
      expect(subject).to be_able_to(:read, create(:purchase_request, cca: cca))
    end

    it 'has no approval abilities' do
      request = create(:purchase_request, cca: cca, status: :safety_review)
      expect(subject).not_to be_able_to(:approve, request)
    end
  end

  # ================================================================
  # Safety Coordinator
  # ================================================================
  describe 'safety coordinator' do
    let(:user) { create(:user, :safety_coordinator) }

    it 'can approve requests at safety review stage' do
      request = create(:purchase_request, status: :safety_review)
      expect(subject).to be_able_to(:approve, request)
    end

    it 'cannot approve requests at finance review stage' do
      request = create(:purchase_request, status: :finance_review)
      expect(subject).not_to be_able_to(:approve, request)
    end

    it 'can decline requests at safety review stage' do
      request = create(:purchase_request, status: :safety_review)
      expect(subject).to be_able_to(:decline, request)
    end

    it 'can request more info at safety stage' do
      request = create(:purchase_request, status: :safety_review)
      expect(subject).to be_able_to(:request_more_info, request)
    end

    it 'can mark safety training' do
      expect(subject).to be_able_to(:mark_safety_training, TrainingRecord.new)
    end

    it 'can view analytics dashboard' do
      expect(subject).to be_able_to(:read, :analytics_dashboard)
    end
  end

  # ================================================================
  # Finance Coordinator
  # ================================================================
  describe 'finance coordinator' do
    let(:user) { create(:user, :finance_coordinator) }

    it 'can approve requests at finance review stage' do
      request = create(:purchase_request, status: :finance_review)
      expect(subject).to be_able_to(:approve, request)
    end

    it 'cannot approve requests at safety review stage' do
      request = create(:purchase_request, status: :safety_review)
      expect(subject).not_to be_able_to(:approve, request)
    end

    it 'can manage budget codes without coordinator approval' do
      expect(subject).to be_able_to(:manage, BudgetCode)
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
    let(:user) { create(:user, :cca_technician) }

    it 'can mark approved requests as ordered' do
      request = create(:purchase_request, status: :approved)
      expect(subject).to be_able_to(:mark_ordered, request)
    end

    it 'can mark approved requests as unable to order' do
      request = create(:purchase_request, status: :approved)
      expect(subject).to be_able_to(:mark_unable_to_order, request)
    end

    it 'cannot mark non-approved requests as ordered' do
      request = create(:purchase_request, status: :safety_review)
      expect(subject).not_to be_able_to(:mark_ordered, request)
    end

    it 'can manage academic accesses' do
      expect(subject).to be_able_to(:manage, AcademicAccess)
    end

    it 'can mark training completion' do
      expect(subject).to be_able_to(:mark_finance_training, TrainingRecord.new)
      expect(subject).to be_able_to(:mark_safety_training, TrainingRecord.new)
    end
  end

  # ================================================================
  # System Administrator
  # ================================================================
  describe 'system administrator' do
    let(:user) { create(:user, :system_admin) }

    it 'can manage academic accesses' do
      expect(subject).to be_able_to(:manage, AcademicAccess)
    end

    it 'can assign roles to users' do
      expect(subject).to be_able_to(:assign_role, User)
    end

    it 'can manage training types' do
      expect(subject).to be_able_to(:manage, TrainingType)
    end

    it 'can mark finance training' do
      expect(subject).to be_able_to(:mark_finance_training, TrainingRecord.new)
    end

    it 'has no approval abilities' do
      request = create(:purchase_request, status: :safety_review)
      expect(subject).not_to be_able_to(:approve, request)
    end
  end

  # ================================================================
  # Global Manager (stretch goal)
  # ================================================================
  describe 'global manager' do
    let(:user) { create(:user, :global_manager) }

    it 'can read the global manager dashboard' do
      expect(subject).to be_able_to(:read, :global_manager_dashboard)
    end

    it 'can export global manager reports' do
      expect(subject).to be_able_to(:export, :global_manager_report)
    end

    it 'can read all CCAs and purchases' do
      expect(subject).to be_able_to(:read, cca)
      expect(subject).to be_able_to(:read, create(:purchase_request, cca: cca))
    end

    it 'cannot approve anything' do
      request = create(:purchase_request, status: :safety_review)
      expect(subject).not_to be_able_to(:approve, request)
    end
  end
end
