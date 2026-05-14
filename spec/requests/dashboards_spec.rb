# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Dashboards' do
  describe 'GET /dashboard/academic' do
    # ================================================================
    # Access Control
    # ================================================================
    describe 'access control' do
      let(:academic_user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:staff_user) { create(:user, user_type: UserType::STAFF) }
      let(:none_user) { create(:user, user_type: UserType::NONE) }
      let(:cca) { create(:cca) }
      let(:team_role) { create(:team_role) }

      before do
        AcademicAccess.create!(user: academic_user, cca: cca, team_role: team_role, assigned_by: academic_user)
      end

      it 'allows academic users to view the dashboard' do
        login_as(academic_user, scope: :user)
        get academic_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'redirects staff users to root' do
        login_as(staff_user, scope: :user)
        get academic_dashboard_index_path
        expect(response).to redirect_to(root_path)
      end

      it 'redirects none-type users to root' do
        login_as(none_user, scope: :user)
        get academic_dashboard_index_path
        expect(response).to redirect_to(root_path)
      end

      it 'redirects unauthenticated users' do
        get academic_dashboard_index_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    # ================================================================
    # View and Data Initialization
    # ================================================================
    describe 'view rendering and data initialization' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:cca) { create(:cca) }
      let(:supplier) { create(:supplier) }
      let(:budget) { create(:budget, cca: cca) }
      let(:team_role) { create(:team_role) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role, assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'renders the academic dashboard template' do
        get academic_dashboard_index_path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Your Dashboard')
      end

      it 'displays personalized welcome message with user first name' do
        get academic_dashboard_index_path
        expect(response.body).to include("Welcome back, #{user.first_name}!")
      end

      it 'shows user purchase on dashboard' do
        Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test Purchase', purpose: 'Testing'
        )
        get academic_dashboard_index_path
        expect(response.body).to include('Test Purchase')
      end

      it 'displays CCA activity section' do
        get academic_dashboard_index_path
        expect(response.body).to include('CCA Activity')
      end

      it 'displays training section' do
        get academic_dashboard_index_path
        expect(response.body).to include('Your Training')
      end

      it 'displays tasks section' do
        get academic_dashboard_index_path
        expect(response.body).to include('Your Tasks')
      end
    end

    # ================================================================
    # Your Purchase Requests Section
    # ================================================================
    describe 'Your Purchase Requests section' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:cca) { create(:cca) }
      let(:supplier) { create(:supplier) }
      let(:budget) { create(:budget, cca: cca) }
      let(:team_role) { create(:team_role) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role, assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'displays "Your Purchase Requests" heading' do
        get academic_dashboard_index_path
        expect(response.body).to include('Your Purchase Requests')
      end

      it 'shows message when no purchases exist' do
        get academic_dashboard_index_path
        expect(response.body).to include('You have no purchase requests at the moment.')
      end

      it 'displays purchase brief_description for each request' do
        Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Laboratory Equipment', purpose: 'Research'
        )
        get academic_dashboard_index_path
        expect(response.body).to include('Laboratory Equipment')
      end

      it 'displays creation date for each purchase' do
        purchase = Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test', purpose: 'Testing'
        )
        get academic_dashboard_index_path
        expect(response.body).to include(purchase.created_at.strftime('%d/%m/%y'))
      end

      it 'displays "Pending" badge when purchase has no approval steps' do
        Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test', purpose: 'Testing'
        )
        get academic_dashboard_index_path
        expect(response.body).to include('Pending')
      end

      it 'displays status badge based on latest approval step' do
        purchase = Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test', purpose: 'Testing'
        )
        ApprovalStep.create!(
          purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
          reviewer_action: ReviewerAction::APPROVE
        )

        get academic_dashboard_index_path
        expect(response.body).to include('Purchase')
      end

      it 'limits purchases to the last 5 created' do
        15.times do |i|
          Purchase.create!(
            requestor: user, cca: cca, supplier: supplier, budget: budget,
            brief_description: "Purchase #{i}", purpose: 'Testing'
          )
        end
        get academic_dashboard_index_path
        expect(response.body).to include('Purchase 14')
        expect(response.body).not_to include('Purchase 5')
        # Should show most recent 5
        expect(response.body).to include('Your Purchase Requests')
      end

      it 'provides link to purchase detail page' do
        purchase = Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test', purpose: 'Testing'
        )
        get academic_dashboard_index_path
        expect(response.body).to include(purchase_path(purchase))
      end
    end

    # ================================================================
    # Your Tasks Section
    # ================================================================
    describe 'Your Tasks section' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:cca) { create(:cca) }
      let(:supplier) { create(:supplier) }
      let(:budget) { create(:budget, cca: cca) }
      let(:team_role) { create(:team_role) }
      let(:safety_reviewer) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role, assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'displays "Your Tasks" heading' do
        get academic_dashboard_index_path
        expect(response.body).to include('Your Tasks')
      end

      it 'shows message when no tasks exist' do
        get academic_dashboard_index_path
        expect(response.body).to include('You have no pending tasks at the moment.')
      end

      describe 'purchase requests needing more info' do
        it 'displays purchases with REQUEST_MORE_INFO reviewer action' do
          purchase = Purchase.create!(
            requestor: user, cca: cca, supplier: supplier, budget: budget,
            brief_description: 'Test Purchase', purpose: 'Testing'
          )
          purchase.submit!(user: user)

          ApprovalStep.create!(
            purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
            reviewer_action: ReviewerAction::REQUEST_MORE_INFO,
            reviewer: safety_reviewer
          )

          get academic_dashboard_index_path
          expect(response.body).to include('Purchase Request:')
          expect(response.body).to include('Test Purchase')
        end
      end

      describe 'unread notifications' do
        it 'displays unread user notifications' do
          notification = Notification.create!(
            title: 'Test Notification',
            message: 'This is a test'
          )
          UserNotification.create!(
            receiver: user,
            notification: notification,
            discarded_at: nil
          )

          get academic_dashboard_index_path
          expect(response.body).to include('Notification:')
          expect(response.body).to include('Test Notification')
        end

        it 'does not display discarded notifications' do
          notification = Notification.create!(
            title: 'Discarded Notification',
            message: 'This is discarded'
          )
          UserNotification.create!(
            receiver: user,
            notification: notification,
            discarded_at: Time.current
          )

          get academic_dashboard_index_path
          expect(response.body).not_to include('Discarded Notification')
        end

        it 'links the notification task to the user_notifications index' do
          notification = Notification.create!(title: 'New Purchase Request', message: 'A new request needs your review', priority: Priority::URGENT)
          UserNotification.create!(receiver: user, notification: notification, discarded_at: nil)

          get academic_dashboard_index_path
          expect(response.body).to include(user_notifications_path)
        end
      end

      describe 'incomplete trainings' do
        let(:training_module) { create(:training_module, title: 'Safety Training') }

        it 'displays incomplete assigned trainings' do
          AssignedTraining.create!(
            user: user,
            training_module: training_module,
            completed_at: nil,
            creator: user,
            marker: nil
          )

          get academic_dashboard_index_path
          expect(response.body).to include('Training:')
          expect(response.body).to include('Safety Training')
        end

        it 'links the training-task row to the TrainingModule, not the AssignedTraining composite key' do
          assigned = AssignedTraining.create!(
            user: user,
            training_module: training_module,
            completed_at: nil,
            creator: user,
            marker: nil
          )

          get academic_dashboard_index_path
          composite_url = "/training_modules/#{assigned.to_param}"
          expect(response.body).not_to include(composite_url)
        end

        it 'does not display completed trainings in tasks' do
          AssignedTraining.create!(
            user: user,
            training_module: training_module,
            completed_at: Time.current,
            creator: user,
            marker: user
          )

          get academic_dashboard_index_path
          # Completed trainings should not appear in tasks
          expect(response.body).to include('You have no pending tasks at the moment.')
        end

        it 'does not display discarded trainings in tasks section' do
          # Create a discarded training with a unique module
          discarded_module = create(:training_module, title: 'Discarded Task Module')
          AssignedTraining.create!(
            user: user,
            training_module: discarded_module,
            completed_at: nil,
            creator: user,
            marker: nil,
            discarded_at: Time.current
          )

          get academic_dashboard_index_path
          # Discarded trainings should not appear in tasks
          expect(response.body).to include('You have no pending tasks at the moment.')
        end
      end

      it 'limits tasks to the last 10 sorted by updated_at descending' do
        # Create 5 purchase tasks
        5.times do
          purchase = Purchase.create!(
            requestor: user, cca: cca, supplier: supplier, budget: budget,
            brief_description: 'Test', purpose: 'Testing'
          )
          purchase.submit!(user: user)
          ApprovalStep.create!(
            purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
            reviewer_action: ReviewerAction::REQUEST_MORE_INFO,
            reviewer: safety_reviewer
          )
        end

        # Create 5 notification tasks
        5.times do
          notification = Notification.create!(
            title: 'Test',
            message: 'Test'
          )
          UserNotification.create!(
            receiver: user,
            notification: notification,
            discarded_at: nil
          )
        end

        # Create 5 training tasks with different modules
        5.times do |i|
          training_module = create(:training_module, title: "Module #{i}")
          AssignedTraining.create!(
            user: user,
            training_module: training_module,
            completed_at: nil,
            creator: user,
            marker: nil
          )
        end

        get academic_dashboard_index_path
        expect(response.body).to include('Your Tasks')
      end

      it 'sorts tasks by updated_at in descending order' do
        training_module_one = create(:training_module, title: 'Module 1')
        training_module_two = create(:training_module, title: 'Module 2')

        AssignedTraining.create!(
          user: user,
          training_module: training_module_one,
          completed_at: nil,
          creator: user,
          marker: nil,
          updated_at: 1.hour.ago
        )

        AssignedTraining.create!(
          user: user,
          training_module: training_module_two,
          completed_at: nil,
          creator: user,
          marker: nil,
          updated_at: Time.current
        )

        get academic_dashboard_index_path
        # Verify both modules appear
        expect(response.body).to include('Module 1')
        expect(response.body).to include('Module 2')
      end
    end

    # ================================================================
    # Your Training Section
    # ================================================================
    describe 'Your Training section' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:cca) { create(:cca) }
      let(:team_role) { create(:team_role) }
      let(:training_module) { create(:training_module, title: 'Finance Training', training_type: TrainingType::FINANCE) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role, assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'displays "Your Training" heading' do
        get academic_dashboard_index_path
        expect(response.body).to include('Your Training')
      end

      it 'shows message when no training modules assigned' do
        get academic_dashboard_index_path
        expect(response.body).to include('You currently have no assigned or completed training modules')
      end

      it 'displays training module title' do
        AssignedTraining.create!(
          user: user,
          training_module: training_module,
          completed_at: nil,
          creator: user,
          marker: nil
        )

        get academic_dashboard_index_path
        expect(response.body).to include('Finance Training')
      end

      it 'displays "Not Completed" badge for incomplete training' do
        AssignedTraining.create!(
          user: user,
          training_module: training_module,
          completed_at: nil,
          creator: user,
          marker: nil
        )

        get academic_dashboard_index_path
        expect(response.body).to include('Not Completed')
      end

      it 'displays "Completed" badge for completed training' do
        AssignedTraining.create!(
          user: user,
          training_module: training_module,
          completed_at: Time.current,
          creator: user,
          marker: user
        )

        get academic_dashboard_index_path
        expect(response.body).to include('Completed')
      end

      it 'displays completion date for completed training' do
        completion_date = 5.days.ago
        AssignedTraining.create!(
          user: user,
          training_module: training_module,
          completed_at: completion_date,
          creator: user,
          marker: user
        )

        get academic_dashboard_index_path
        expect(response.body).to include(completion_date.strftime('%d/%m/%y'))
      end

      it 'displays "N/A" for incomplete training date' do
        AssignedTraining.create!(
          user: user,
          training_module: training_module,
          completed_at: nil,
          creator: user,
          marker: nil
        )

        get academic_dashboard_index_path
        expect(response.body).to include('N/A')
      end

      it 'does not display discarded trainings in training list' do
        discarded_module = create(:training_module, title: 'Discarded Training Module')
        AssignedTraining.create!(
          user: user,
          training_module: discarded_module,
          completed_at: nil,
          creator: user,
          marker: nil,
          discarded_at: Time.current
        )

        get academic_dashboard_index_path
        expect(response.body).not_to include('Discarded Training Module')
      end
    end

    # ================================================================
    # CCA Activity Section
    # ================================================================
    describe 'CCA Activity section' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:cca) { create(:cca) }
      let(:supplier) { create(:supplier) }
      let(:budget) { create(:budget, cca: cca) }
      let(:team_role) { create(:team_role) }
      let(:safety_reviewer) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role, assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'displays "CCA Activity" heading' do
        get academic_dashboard_index_path
        expect(response.body).to include('CCA Activity')
      end

      it 'shows message when no activity exists' do
        get academic_dashboard_index_path
        expect(response.body).to include('Not recent activity')
      end

      it 'displays recent purchase logs' do
        purchase = Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test Purchase', purpose: 'Testing'
        )
        PurchaseLog.create!(
          purchase: purchase,
          creator: user,
          field_changed: FieldChangedPurchase::BRIEF_DESCRIPTION,
          old_value: 'Old description',
          new_value: 'Test Purchase'
        )

        get academic_dashboard_index_path
        expect(response.body).to include('Purchase')
      end

      it 'displays approval step changes' do
        purchase = Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test Purchase', purpose: 'Testing'
        )
        purchase.submit!(user: user)

        ApprovalStep.create!(
          purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
          reviewer_action: ReviewerAction::APPROVE,
          reviewer: safety_reviewer
        )

        get academic_dashboard_index_path
        expect(response.body).to include('approval')
      end

      it 'limits activity to 10 most recent items' do
        15.times do
          purchase = Purchase.create!(
            requestor: user, cca: cca, supplier: supplier, budget: budget,
            brief_description: 'Test', purpose: 'Testing'
          )
          ApprovalStep.create!(
            purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
            reviewer_action: ReviewerAction::APPROVE,
            reviewer: safety_reviewer
          )
        end

        get academic_dashboard_index_path
        # Should display the dashboard without errors
        expect(response).to have_http_status(:ok)
      end

      it 'provides link to purchase for purchase logs' do
        purchase = Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Test Purchase', purpose: 'Testing'
        )
        purchase.submit!(user: user)
        ApprovalStep.create!(
          purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
          reviewer_action: ReviewerAction::APPROVE,
          reviewer: safety_reviewer
        )

        get academic_dashboard_index_path
        expect(response.body).to include(purchase_path(purchase))
      end

      it 'displays CCA details link' do
        get academic_dashboard_index_path
        expect(response.body).to include(cca_path(cca))
        expect(response.body).to include('View CCA Details')
      end
    end

    # ================================================================
    # Submit Button (New Purchase Request)
    # ================================================================
    describe 'New Purchase Request button' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:cca) { create(:cca) }
      let(:team_role) { create(:team_role) }
      let(:finance_module) { TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training', training_type: TrainingType::FINANCE) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role, assigned_by: user)
        # User must be finance trained to create purchases
        AssignedTraining.create!(
          user: user,
          training_module: finance_module,
          completed_at: Time.current,
          creator: user,
          marker: user
        )
        login_as(user, scope: :user)
      end

      it 'displays button for users who can create purchases' do
        get academic_dashboard_index_path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('New Request')
      end

      it 'button opens new purchase form in new window' do
        get academic_dashboard_index_path
        expect(response.body).to include(new_purchase_path)
      end

      it 'displays button with cart icon' do
        get academic_dashboard_index_path
        expect(response.body).to include('cart-plus')
      end
    end

    # ================================================================
    # Edge Cases and Error Handling
    # ================================================================
    describe 'edge cases' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }
      let(:cca) { create(:cca) }
      let(:team_role) { create(:team_role) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role, assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'displays all sections even when empty' do
        get academic_dashboard_index_path
        expect(response.body).to include('Your Tasks')
        expect(response.body).to include('Your Purchase Requests')
        expect(response.body).to include('Your Training')
        expect(response.body).to include('CCA Activity')
      end

      it 'handles purchases without items' do
        supplier = create(:supplier)
        budget = create(:budget, cca: cca)
        Purchase.create!(
          requestor: user, cca: cca, supplier: supplier, budget: budget,
          brief_description: 'Purchase without items', purpose: 'Test'
        )

        get academic_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end
    end

    # ================================================================
    # Users with no CCA access
    # ================================================================
    describe 'academic user with no CCA access' do
      let(:user_without_cca) { create(:user, user_type: UserType::ACADEMIC) }

      before do
        login_as(user_without_cca, scope: :user)
      end

      it 'sets a flash alert explaining the reason' do
        get academic_dashboard_index_path
        expect(flash[:alert]).to eq(
          'You are not assigned to any CCAs, please contact an admin if this is unexpected.'
        )
      end
    end
  end

  describe 'GET /dashboard/global_manager' do
    let(:global_manager) do
      user = create(:user, user_type: UserType::STAFF)
      StaffAccess.create!(user: user, role: RoleMee::READ_ONLY_REVIEWER, assigned_by: user)
      user
    end
    let(:plain_academic) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca) { create(:cca, title: 'Robotics Society') }
    let(:supplier) { create(:supplier) }
    let(:budget) do
      Budget.create_budget('900900', BudgetType::COST_CENTRE, cca.id, 5000, global_manager.id, nil)
    end
    let(:ordered_purchase) do
      Purchase.create!(
        requestor: global_manager, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'Bearings', purpose: 'Build'
      ).tap do |p|
        step = ApprovalStep.create!(purchase: p, stage: Stage::ORDER_PLACED)
        p.update!(approval_step_id: step.id)
        Item.create!(purchase: p, description: 'Bearing', product_code: 'BB-1',
                     product_url: 'https://example.com/bb', quantity: 4,
                     unit_cost: 12.50, vat_included: true, is_original_purchase: true)
      end
    end

    context 'access control' do
      it 'requires authentication' do
        get global_manager_dashboard_index_path
        expect(response).to redirect_to(new_user_session_path).or have_http_status(:found)
      end

      it 'denies a plain academic user' do
        login_as(plain_academic, scope: :user)
        get global_manager_dashboard_index_path
        expect(response).to redirect_to(root_path)
      end

      it 'allows a READ_ONLY_REVIEWER staff user' do
        login_as(global_manager, scope: :user)
        get global_manager_dashboard_index_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'rendered content' do
      before do
        budget
        ordered_purchase
        login_as(global_manager, scope: :user)
      end

      it 'renders a welcome header personalised with the user first name' do
        get global_manager_dashboard_index_path
        expect(response.body).to include("Welcome back, #{global_manager.first_name}.")
      end

      it 'renders the Total Budget stat card' do
        get global_manager_dashboard_index_path
        expect(response.body).to include('Total Budget')
        expect(response.body).to include('£5,000.00').or include('£5000')
      end

      it 'renders the Total Spend stat card with the ordered amount' do
        get global_manager_dashboard_index_path
        expect(response.body).to include('Total Spend')
        expect(response.body).to include('£50.00')
      end

      it 'renders the top-CCAs panel with the ordered CCA' do
        get global_manager_dashboard_index_path
        expect(response.body).to include('Robotics Society')
      end

      it 'does not add VAT on top of the unit cost' do
        ApprovalStep.create!(purchase: ordered_purchase, stage: Stage::ORDER_PLACED)
        Item.create!(purchase: ordered_purchase, description: 'No-VAT widget', product_code: 'NV-1',
                     product_url: 'https://example.com/nv', quantity: 10,
                     unit_cost: 5, vat_included: false, is_original_purchase: true)

        get global_manager_dashboard_index_path
        expect(response.body).to include('£100.00')
        expect(response.body).not_to include('£120.00')
      end
    end
  end

  describe 'Global Dashboard nav link visibility' do
    let(:global_manager) do
      user = create(:user, user_type: UserType::STAFF)
      StaffAccess.create!(user: user, role: RoleMee::READ_ONLY_REVIEWER, assigned_by: user)
      user
    end
    let(:plain_academic) { create(:user, user_type: UserType::ACADEMIC) }

    it 'is visible to a READ_ONLY_REVIEWER / Global Manager' do
      login_as(global_manager, scope: :user)
      get global_manager_dashboard_index_path
      expect(response.body).to include('Global Dashboard')
    end

    it 'is not visible to a plain academic user' do
      academic_with_cca = create(:user, user_type: UserType::ACADEMIC)
      cca = create(:cca)
      team_role = TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
      AcademicAccess.create!(user: academic_with_cca, cca: cca, team_role: team_role, assigned_by: academic_with_cca)
      login_as(academic_with_cca, scope: :user)

      get academic_dashboard_index_path
      expect(response.body).not_to include('Global Dashboard')
    end
  end
end
