# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Staff Dashboard', type: :request do
  describe 'GET /dashboard/staff' do
    # ================================================================
    # Access control
    # ================================================================
    describe 'access control' do
      let(:cca) { create(:cca) }

      it 'returns 200 for safety_team' do
        login_as(create(:user, :safety_team), scope: :user)
        get staff_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'returns 200 for safety_coordinator' do
        login_as(create(:user, :safety_coordinator), scope: :user)
        get staff_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'returns 200 for finance_team' do
        login_as(create(:user, :finance_team), scope: :user)
        get staff_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'returns 200 for finance_coordinator' do
        login_as(create(:user, :finance_coordinator), scope: :user)
        get staff_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'returns 200 for cca_technician' do
        login_as(create(:user, :cca_technician), scope: :user)
        get staff_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'returns 200 for system_admin' do
        # Requires `can :read, :analytics_dashboard` to be added to
        # system_admin_permissions in app/models/ability.rb. If this fails
        # with a redirect, that ability rule is missing.
        login_as(create(:user, :system_admin), scope: :user)
        get staff_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'redirects a staff user with no role-granting StaffAccess' do
        login_as(create(:user, user_type: UserType::STAFF), scope: :user)
        get staff_dashboard_index_path
        expect(response).to redirect_to(root_path)
      end

      it 'redirects unauthenticated users to sign-in' do
        get staff_dashboard_index_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    # ================================================================
    # Welcome + notifications
    # ================================================================
    describe 'welcome and notifications card' do
      let(:user) { create(:user, :finance_team, first_name: 'Jordan') }

      before { login_as(user, scope: :user) }

      it 'renders the personalised welcome message' do
        get staff_dashboard_index_path
        expect(response.body).to include('Welcome back, Jordan.')
      end

      # it 'shows zero unread when there are no notifications' do
      #   get staff_dashboard_index_path
      #   expect(response.body).to include('Unread notifications')
      # end

      it 'counts only undiscarded user notifications' do
        active = create(:notification, title: 'Active')
        discarded = create(:notification, title: 'Discarded')
        UserNotification.create!(receiver: user, notification: active)
        UserNotification.create!(receiver: user, notification: discarded, discarded_at: Time.current)

        get staff_dashboard_index_path
        expect(controller.instance_variable_get(:@unread_notification_count)).to eq(1)
      end
    end

    # ================================================================
    # Safety widgets
    # ================================================================
    describe 'safety widgets' do
      let(:safety_user) { create(:user, :safety_team) }
      let(:cca)         { create(:cca) }
      let(:supplier)    { create(:supplier) }
      let(:budget)      { create(:budget, cca: cca) }
      let(:student)     { create(:user, user_type: UserType::ACADEMIC) }

      before { login_as(safety_user, scope: :user) }

      def submit_at_safety(brief = 'Safety pending purchase')
        purchase = Purchase.create!(
          requestor: student, cca: cca, supplier: supplier, budget: budget,
          brief_description: brief, purpose: 'Test'
        )
        purchase.submit!(user: student)
        purchase
      end

      it 'renders the Safety Review section header' do
        get staff_dashboard_index_path
        expect(response.body).to include('Safety Review')
        expect(response.body).to include('Pending Safety Reviews')
      end

      it 'shows pending safety-stage purchases' do
        submit_at_safety('Lithium batteries')
        get staff_dashboard_index_path
        expect(response.body).to include('Lithium batteries')
      end

      it 'does not show finance-stage purchases in safety pending' do
        other_safety = create(:user, :safety_team)
        purchase = submit_at_safety('Finance-only purchase')
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: other_safety,
          action: ReviewerAction::APPROVE
        )

        get staff_dashboard_index_path
        expect(response.body).not_to include('Finance-only purchase')
      end

      it 'shows the empty state when no safety reviews are pending' do
        get staff_dashboard_index_path
        expect(response.body).to include("No purchase requests waiting for safety review")
      end

      it 'shows safety-stage requests awaiting student response' do
        purchase = submit_at_safety('Awaiting student clarification')
        purchase.transition_to!(
          next_stage: nil,
          reviewer: safety_user,
          action: ReviewerAction::REQUEST_MORE_INFO,
          comment: 'Please clarify'
        )

        get staff_dashboard_index_path
        expect(response.body).to include('Awaiting Student Response')
        expect(response.body).to include('Awaiting student clarification')
      end

      it 'shows the reviewer\'s own recent safety decisions' do
        purchase = submit_at_safety('Approved by me')
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_user,
          action: ReviewerAction::APPROVE
        )

        get staff_dashboard_index_path
        expect(response.body).to include('Your Recent Safety Decisions')
        expect(response.body).to include('Approved by me')
      end

      it 'shows the four stat tiles' do
        get staff_dashboard_index_path
        expect(response.body).to include('Pending Review')
        expect(response.body).to include('Avg days waiting')
        expect(response.body).to include('Reviewed this week')
        expect(response.body).to include('Open across system')
      end
    end

    # ================================================================
    # Finance widgets
    # ================================================================
    describe 'finance widgets' do
      let(:finance_user) { create(:user, :finance_team) }
      let(:cca)          { create(:cca) }
      let(:supplier)     { create(:supplier) }
      let(:budget)       { create(:budget, cca: cca) }
      let(:student)      { create(:user, user_type: UserType::ACADEMIC) }
      let(:safety_user)  { create(:user, :safety_team) }

      before { login_as(finance_user, scope: :user) }

      def advance_to_finance(brief)
        purchase = Purchase.create!(
          requestor: student, cca: cca, supplier: supplier, budget: budget,
          brief_description: brief, purpose: 'Test'
        )
        purchase.submit!(user: student)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_user,
          action: ReviewerAction::APPROVE
        )
        purchase
      end

      it 'renders the Finance Review section' do
        get staff_dashboard_index_path
        expect(response.body).to include('Finance Review')
        expect(response.body).to include('Pending Finance Reviews')
      end

      it 'shows pending finance-stage purchases' do
        advance_to_finance('Drone parts pending finance')
        get staff_dashboard_index_path
        expect(response.body).to include('Drone parts pending finance')
      end

      it 'does not show safety-stage purchases in finance pending' do
        Purchase.create!(
          requestor: student, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Still at safety', purpose: 'Test'
        ).submit!(user: student)

        get staff_dashboard_index_path
        # Page may show the title in another widget area, but it should
        # not be in the finance pending list, assert by checking it's
        # absent from the section between the headings.
        expect(response.body).not_to include('Still at safety')
      end

      it 'renders the budget warnings widget header' do
        get staff_dashboard_index_path
        expect(response.body).to include('Budget Warnings')
      end

      it 'flags a CCA whose open purchase value exceeds 80% of allocation' do
        # The :budget factory does not link a budget_datum, so we wire
        # one up by hand so compute_budget_warnings sees a non-zero total.
        datum = BudgetDatum.create!(budget: budget, value: 100)
        budget.update!(budget_data_id: datum.id)

        purchase = advance_to_finance('Big spend')

        purchase.items.create!(
          description: 'Expensive part', product_code: 'X-1',
          product_url: 'https://example.com', quantity: 1, unit_cost: 90,
          vat_included: true,
          is_original_purchase: true,
          # in theory, this should not be an original purchase and should have a log_creator_id
          # but idk how this spec stuff works and when I try and use 'student' as my log creator it errors me
          # and it doesn't actually matter for what this is testing so...
        )

        get staff_dashboard_index_path
        expect(response.body).to include(cca.title)
        expect(response.body).to match(/9[0-9]%/)
      end

      it 'does not flag a CCA whose open value is below threshold' do
        datum = BudgetDatum.create!(budget: budget, value: 1000)
        budget.update!(budget_data_id: datum.id)

        purchase = advance_to_finance('Small spend')
        purchase.items.create!(
          description: 'Cheap part', product_code: 'X-2',
          product_url: 'https://example.com', quantity: 1, unit_cost: 10,
          vat_included: true, is_original_purchase: true,
        # in theory, this should not be an original purchase and should have a log_creator_id
        # but idk how this spec stuff works and when I try and use 'student' as my log creator it errors me
        # and it doesn't actually matter for what this is testing so...
        )

        get staff_dashboard_index_path
        expect(response.body).to include('No CCAs are near their budget cap')
      end

      it 'shows the reviewer\'s own recent finance decisions' do
        purchase = advance_to_finance('Approved by finance')
        purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_user,
          action: ReviewerAction::APPROVE
        )

        get staff_dashboard_index_path
        expect(response.body).to include('Your Recent Finance Decisions')
        expect(response.body).to include('Approved by finance')
      end

      it 'shows the four stat tiles' do
        get staff_dashboard_index_path
        expect(response.body).to include('Pending Review')
        expect(response.body).to include('Avg days waiting')
        expect(response.body).to include('Reviewed this week')
        expect(response.body).to include('Open across system')
      end
    end

    # ================================================================
    # Technician widgets
    # ================================================================
    describe 'technician widgets' do
      let(:tech)        { create(:user, :cca_technician) }
      let(:cca)         { create(:cca) }
      let(:supplier)    { create(:supplier) }
      let(:budget)      { create(:budget, cca: cca) }
      let(:student)     { create(:user, user_type: UserType::ACADEMIC) }
      let(:safety_user)  { create(:user, :safety_team) }
      let(:finance_user) { create(:user, :finance_team) }

      before { login_as(tech, scope: :user) }

      def advance_to_order_approved(brief)
        purchase = Purchase.create!(
          requestor: student, cca: cca, supplier: supplier, budget: budget,
          brief_description: brief, purpose: 'Test'
        )
        purchase.submit!(user: student)
        purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW,
                                reviewer: safety_user, action: ReviewerAction::APPROVE)
        purchase.transition_to!(next_stage: Stage::ORDER_APPROVED,
                                reviewer: finance_user, action: ReviewerAction::APPROVE)
        purchase
      end

      it 'renders the Order Placement section' do
        get staff_dashboard_index_path
        expect(response.body).to include('Order Placement')
        expect(response.body).to include('Awaiting Order Placement')
      end

      it 'shows order-approved purchases waiting to be ordered' do
        advance_to_order_approved('Ready to order')
        get staff_dashboard_index_path
        expect(response.body).to include('Ready to order')
      end

      it 'shows recently ordered purchases' do
        purchase = advance_to_order_approved('Already ordered')
        purchase.mark_ordered!(user: tech)

        get staff_dashboard_index_path
        expect(response.body).to include('Recently Ordered')
        expect(response.body).to include('Already ordered')
      end

      it 'shows purchases stuck at UNABLE_TO_ORDER (legacy)' do
        purchase = advance_to_order_approved('Out of stock')
        step = ApprovalStep.create!(purchase: purchase, stage: Stage::UNABLE_TO_ORDER)
        purchase.update!(approval_step_id: step.id)

        get staff_dashboard_index_path
        expect(response.body).to include('Unable to Order')
        expect(response.body).to include('Out of stock')
      end

      it 'shows the four stat tiles' do
        get staff_dashboard_index_path
        expect(response.body).to include('Awaiting order')
        expect(response.body).to include('Avg days waiting')
        expect(response.body).to include('Reviewed this week')
        expect(response.body).to include('Open across system')
      end
    end

    # ================================================================
    # Sysadmin widgets
    # ================================================================
    describe 'sysadmin widgets' do
      let(:admin) { create(:user, :system_admin) }

      before { login_as(admin, scope: :user) }

      it 'renders the System Overview section with the four stat cards' do
        get staff_dashboard_index_path
        # expect(response.body).to include('System Overview')
        expect(response.body).to include('Active users')
        expect(response.body).to include('Active CCAs')
        expect(response.body).to include('Open purchases')
        expect(response.body).to include('Training modules')
      end

      it 'shows recent approval activity in a table' do
        cca = create(:cca)
        supplier = create(:supplier)
        budget = create(:budget, cca: cca)
        student = create(:user, user_type: UserType::ACADEMIC)
        safety = create(:user, :safety_team)

        purchase = Purchase.create!(
          requestor: student, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Recent activity item', purpose: 'Test'
        )
        purchase.submit!(user: student)
        purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW,
                                reviewer: safety, action: ReviewerAction::APPROVE)

        get staff_dashboard_index_path
        expect(response.body).to include('Recent Approval Activity')
        expect(response.body).to include('Recent activity item')
      end

      it 'links each stat card to its admin index page' do
        get staff_dashboard_index_path
        expect(response.body).to include(users_path)
        expect(response.body).to include(manage_ccas_path)
        expect(response.body).to include(assigned_trainings_path)
      end
    end

    # ================================================================
    # Multi-role user
    # ================================================================
    describe 'a user holding more than one staff role' do
      let(:user) { create(:user, :safety_team) }

      before do
        StaffAccess.create!(user: user, role: RoleMee::FINANCE_TEAM, assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'renders both safety and finance sections' do
        get staff_dashboard_index_path
        expect(response.body).to include('Safety Review')
        expect(response.body).to include('Finance Review')
      end

      it 'does not render technician or sysadmin sections' do
        get staff_dashboard_index_path
        expect(response.body).not_to include('Order Placement')
        expect(response.body).not_to include('System Overview')
      end
    end
  end
end
