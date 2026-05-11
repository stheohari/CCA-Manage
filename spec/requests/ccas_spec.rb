# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'CCAs' do
  # ============================================================================
  # Setup: Create users with different roles and CCA assignments
  # ============================================================================
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }
  let(:finance_trained_student) do
    user = create(:user, user_type: UserType::ACADEMIC)
    finance_module = TrainingModule.find_or_create_by!(title: 'Finance', description: 'Finance training')
    AssignedTraining.create!(
      user: user,
      training_module: finance_module,
      completed_at: Time.current,
      marker_id: user.id,
      creator_id: user.id
    )
    user
  end
  let(:academic_lead) { create(:user, user_type: UserType::ACADEMIC) }
  let(:finance_coordinator) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }
  let(:finance_team) { create(:user, :finance_team, user_type: UserType::STAFF) }
  let(:safety_coordinator) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:cca) { create(:cca) }
  let(:other_cca) { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }
  let(:team_role_student) do
    TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
  end
  let(:team_role_lead) do
    TeamRole.find_or_create_by!(role_name: 'Academic Lead', role_type: RoleTypeAcademic::ACADEMIC_LEAD)
  end
  let(:team_role_finance_officer) do
    TeamRole.find_or_create_by!(role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER)
  end

  # ============================================================================
  # Helper: Create a completed purchase (ready for display)
  # ============================================================================
  def create_completed_purchase(cca_obj, requestor_obj, attributes = {})
    purchase = Purchase.create!(
      requestor: requestor_obj,
      cca: cca_obj,
      supplier: supplier,
      budget: create(:budget, cca: cca_obj),
      brief_description: attributes[:brief_description] || 'Test Purchase',
      purpose: attributes[:purpose] || 'Testing',
      risk_assessment_url: attributes[:risk_assessment_url],
      technical_file_url: attributes[:technical_file_url]
    )

    # Create items for the purchase
    Item.create!(
      purchase: purchase,
      description: 'Test Item',
      product_code: 'TEST-001',
      product_url: 'https://example.com',
      quantity: 1,
      unit_cost: 50.0,
      vat_included: true,
      is_original_purchase: true
    )

    # Submit and approve through stages
    safety_reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
    finance_reviewer = create(:user, :finance_coordinator, user_type: UserType::STAFF)

    purchase.submit!(user: requestor_obj)
    purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
    purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
    purchase.mark_ordered!(user: finance_reviewer)

    purchase
  end

  def create_incomplete_purchase(cca_obj, requestor_obj, attributes = {})
    purchase = Purchase.create!(
      requestor: requestor_obj,
      cca: cca_obj,
      supplier: supplier,
      budget: create(:budget, cca: cca_obj),
      brief_description: attributes[:brief_description] || 'Test Purchase',
      purpose: attributes[:purpose] || 'Testing',
      risk_assessment_url: attributes[:risk_assessment_url],
      technical_file_url: attributes[:technical_file_url]
    )

    # Create items for the purchase
    Item.create!(
      purchase: purchase,
      description: 'Test Item',
      product_code: 'TEST-001',
      product_url: 'https://example.com',
      quantity: 1,
      unit_cost: 50.0,
      vat_included: true,
      is_original_purchase: true
    )

    # Submit and approve through the first stages
    safety_reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
    purchase.submit!(user: requestor_obj)
    purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)

    purchase
  end

  # ============================================================================
  # GET /ccas/:id (Show Action)
  # ============================================================================
  describe 'GET /ccas/:id' do
    context 'when student views their own CCA' do
      before do
        AcademicAccess.create!(
          user: student,
          cca: cca,
          team_role: team_role_student,
          assigned_by: student
        )
        login_as(student, scope: :user)
      end

      it 'returns a successful response' do
        get cca_path(cca)
        expect(response).to have_http_status(:ok)
      end

      it 'displays CCA title and description' do
        get cca_path(cca)
        expect(response.body).to include(cca.title)
        expect(response.body).to include(cca.description)
      end

      it 'displays risk assessment link when present' do
        cca.update!(risk_assessment_url: 'https://example.com/risk.pdf')
        get cca_path(cca)
        expect(response.body).to include('Risk assessment link for this CCA:')
        expect(response.body).to include('https://example.com/risk.pdf')
      end

      it 'displays CCA members with their roles' do
        other_student = create(:user, user_type: UserType::ACADEMIC)
        AcademicAccess.create!(
          user: other_student,
          cca: cca,
          team_role: team_role_finance_officer,
          assigned_by: student
        )

        get cca_path(cca)
        expect(response.body).to include(student.first_name)
        expect(response.body).to include(student.surname)
        expect(response.body).to include('Student')
        expect(response.body).to include(other_student.first_name)
        expect(response.body).to include(other_student.surname)
        expect(response.body).to include('Finance Officer')
      end

      it 'displays Recent Activity section' do
        get cca_path(cca)
        expect(response.body).to include('Recent Activity')
      end
    end

    context 'when student views another student\'s CCA' do
      let(:other_student) { create(:user, user_type: UserType::ACADEMIC) }

      before do
        AcademicAccess.create!(
          user: student,
          cca: cca,
          team_role: team_role_student,
          assigned_by: student
        )
        AcademicAccess.create!(
          user: other_student,
          cca: other_cca,
          team_role: team_role_student,
          assigned_by: other_student
        )
        login_as(student, scope: :user)
      end

      it 'denies access to other student\'s CCA' do
        get cca_path(other_cca)
        expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
      end
    end

    context 'when Academic Lead views supervised CCAs' do
      before do
        AcademicAccess.create!(
          user: academic_lead,
          cca: cca,
          team_role: team_role_lead,
          assigned_by: academic_lead
        )
        login_as(academic_lead, scope: :user)
      end

      it 'returns a successful response for supervised CCA' do
        get cca_path(cca)
        expect(response).to have_http_status(:ok)
      end

      it 'displays the supervised CCA' do
        get cca_path(cca)
        expect(response.body).to include(cca.title)
        expect(response.body).to include(cca.description)
      end

      it 'denies access to unsupervised CCA' do
        get cca_path(other_cca)
        expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
      end
    end

    context 'when Finance Coordinator views any CCA' do
      before { login_as(finance_coordinator, scope: :user) }

      it 'can view any CCA' do
        get overview_ccas_path + "?cca_id=#{cca.id}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(cca.title)
      end
    end

    context 'when Finance Team views any CCA' do
      before { login_as(finance_team, scope: :user) }

      it 'can view any CCA' do
        get overview_ccas_path + "?cca_id=#{cca.id}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(cca.title)
      end
    end

    context 'when Safety Coordinator views any CCA' do
      before { login_as(safety_coordinator, scope: :user) }

      it 'can view any CCA' do
        get overview_ccas_path + "?cca_id=#{cca.id}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(cca.title)
      end
    end

    context 'when unauthenticated user accesses CCA' do
      it 'redirects to login' do
        get cca_path(cca)
        expect(response).to redirect_to(new_user_session_path).or have_http_status(:found)
      end
    end

    # ==========================================================================
    # Manage Budgets link visibility
    #
    # The link points at BudgetsController write actions, so it must only
    # render for roles that hold :manage Budget. Read-only roles still see
    # the inline budgets table (gated by :read Budget) but no link.
    # ==========================================================================
    describe 'F-020 Manage Budgets link visibility' do
      context 'when a finance team user views any CCA' do
        before { login_as(finance_team, scope: :user) }

        it 'renders the Manage Budgets link' do
          get cca_path(cca)
          expect(response.body).to include('Manage Budgets')
        end
      end

      context 'when a finance officer student views their own CCA' do
        let(:finance_officer_student) { create(:user, user_type: UserType::ACADEMIC) }

        before do
          AcademicAccess.create!(
            user: finance_officer_student,
            cca: cca,
            team_role: team_role_finance_officer,
            assigned_by: finance_officer_student
          )
          login_as(finance_officer_student, scope: :user)
        end

        it 'still renders the inline budgets section heading' do
          get cca_path(cca)
          expect(response.body).to include('Budgets')
        end

        it 'does not render the Manage Budgets link' do
          get cca_path(cca)
          expect(response.body).not_to include('Manage Budgets')
        end
      end

      context 'when an academic lead views their led CCA' do
        before do
          AcademicAccess.create!(
            user: academic_lead,
            cca: cca,
            team_role: team_role_lead,
            assigned_by: academic_lead
          )
          login_as(academic_lead, scope: :user)
        end

        it 'does not render the Manage Budgets link' do
          get cca_path(cca)
          expect(response.body).not_to include('Manage Budgets')
        end
      end
    end

    describe 'active members and per-CCA roles' do
      let(:other_cca) { create(:cca) }
      let(:active_user) { create(:user, user_type: UserType::ACADEMIC, first_name: 'Aria', surname: 'Active') }
      let(:revoked_user) { create(:user, user_type: UserType::ACADEMIC, first_name: 'Rex', surname: 'Revoked') }
      let(:multi_cca_user) { create(:user, user_type: UserType::ACADEMIC, first_name: 'Mira', surname: 'Multi') }
      let(:role_student) do
        TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
      end
      let(:role_lead) do
        TeamRole.find_or_create_by!(role_name: 'Project Lead', role_type: RoleTypeAcademic::PROJECT_LEAD)
      end

      before do
        AcademicAccess.create!(user: active_user, cca: cca, team_role: role_student, assigned_by: active_user)
        AcademicAccess.create!(user: revoked_user, cca: cca, team_role: role_student,
                               assigned_by: revoked_user, revoked_at: Time.current)
        AcademicAccess.create!(user: multi_cca_user, cca: other_cca, team_role: role_student,
                               assigned_by: multi_cca_user)
        AcademicAccess.create!(user: multi_cca_user, cca: cca, team_role: role_lead, assigned_by: multi_cca_user)
        login_as(active_user, scope: :user)
      end

      it 'does not show revoked members' do
        get cca_path(cca)
        expect(response.body).not_to include('Rex Revoked')
      end

      it 'shows the role for the current CCA, not an arbitrary other CCA' do
        get cca_path(cca)
        expect(response.body).to include('Mira Multi')
        expect(response.body).to include('Project Lead')
      end
    end
  end

  # ============================================================================
  # GET /ccas/purchases (Purchases Action)
  # ============================================================================
  describe 'GET /ccas/purchases' do
    before do
      AcademicAccess.create!(
        user: student,
        cca: cca,
        team_role: team_role_student,
        assigned_by: student
      )
    end

    context 'when user has no CCA assignment' do
      let(:unassigned_user) { create(:user, user_type: UserType::ACADEMIC) }

      before { login_as(unassigned_user, scope: :user) }

      it 'redirects with an alert message' do
        get purchases_ccas_path
        expect(response).to redirect_to('/')
        expect(response.location).to include('/')
      end
    end

    context 'when user has CCA assignment' do
      before { login_as(student, scope: :user) }

      it 'returns a successful response' do
        get purchases_ccas_path
        expect(response).to have_http_status(:ok)
      end

      it 'displays CCA title in page header' do
        get purchases_ccas_path
        expect(response.body).to include("Open and closed purchase requests for #{cca.title}.")
      end

      it 'shows completed and incomplete purchases from the user\'s CCA' do
        # Create a completed purchase
        create_completed_purchase(
          cca,
          student,
          brief_description: 'Completed Purchase'
        )

        # Create a pending purchase (not completed)
        create_incomplete_purchase(
          cca,
          student,
          brief_description: 'Pending Purchase'
        )

        get purchases_ccas_path
        expect(response.body).to include('Completed Purchase')
        expect(response.body).to include('Pending Purchase')
      end

      it 'only shows purchases from the user\'s assigned CCA' do
        create_completed_purchase(cca, student, brief_description: 'CCA Purchase')
        create_completed_purchase(other_cca, student, brief_description: 'Other CCA Purchase')

        get purchases_ccas_path
        expect(response.body).to include('CCA Purchase')
        expect(response.body).not_to include('Other CCA Purchase')
      end

      it 'displays minimal purchase details: description, supplier, approval status' do
        purchase = create_completed_purchase(
          cca,
          student,
          brief_description: 'Test Equipment',
          purpose: 'Lab testing'
        )

        get purchases_ccas_path
        expect(response.body).to include('Test Equipment')
        expect(response.body).to include(purchase.supplier.supplier_name)
        expect(response.body).not_to include('Lab testing')
      end

      it 'displays cost total for each purchase' do
        purchase = create_completed_purchase(cca, student)
        Item.create!(
          purchase: purchase,
          description: 'Item 1',
          product_code: 'I1',
          product_url: 'https://example.com',
          quantity: 2,
          unit_cost: 25.0,
          vat_included: false,
          is_original_purchase: true
          # in theory, this should not be an original purchase and should have a log_creator_id
          # but idk how this spec stuff works and when I try and use 'student' as my log creator it errors me
          # and it doesn't actually matter for what this is testing so...
        )

        get purchases_ccas_path
        expect(response.body).to include("£#{purchase.items.reduce(0) { |sum, item| sum + item.total_cost }}")
      end

      it 'displays requestor name' do
        create_completed_purchase(cca, student)
        get purchases_ccas_path
        expect(response.body).to include(student.first_name)
        expect(response.body).to include(student.surname)
      end

      it 'displays trusted supplier status' do
        trusted_supplier = create(:supplier, trusted: true)
        untrusted_supplier = create(:supplier, trusted: false)

        purchase1 = Purchase.create!(
          requestor: student,
          cca: cca,
          supplier: trusted_supplier,
          budget: budget,
          brief_description: 'Trusted',
          purpose: 'Test'
        )
        Item.create!(
          purchase: purchase1,
          description: 'Item',
          product_code: 'T1',
          product_url: 'https://example.com',
          quantity: 1,
          unit_cost: 10.0,
          vat_included: true, is_original_purchase: true
        )

        purchase2 = Purchase.create!(
          requestor: student,
          cca: cca,
          supplier: untrusted_supplier,
          budget: budget,
          brief_description: 'Untrusted',
          purpose: 'Test'
        )
        Item.create!(
          purchase: purchase2,
          description: 'Item',
          product_code: 'U1',
          product_url: 'https://example.com',
          quantity: 1,
          unit_cost: 10.0,
          vat_included: true, is_original_purchase: true
        )

        # Approve both
        safety_reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
        finance_reviewer = create(:user, :finance_coordinator, user_type: UserType::STAFF)

        [purchase1, purchase2].each do |p|
          p.submit!(user: student)
          p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
          p.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
          p.mark_ordered!(user: finance_reviewer)
        end

        get purchases_ccas_path
        # Should display both check and x icons for trusted status
        expect(response.body).to include('check')
        expect(response.body).to include('x')
      end
    end

    context 'with search functionality' do
      before { login_as(student, scope: :user) }

      it 'searches by purchase description' do
        create_completed_purchase(cca, student, brief_description: 'Raspberry Pi')
        create_completed_purchase(cca, student, brief_description: 'Arduino Board')

        get purchases_ccas_path, params: {
          q: { brief_description_or_requestor_surname_or_supplier_supplier_name_cont: 'Raspberry' }
        }

        expect(response.body).to include('Raspberry Pi')
        expect(response.body).not_to include('Arduino Board')
      end

      it 'searches by requestor surname' do
        requestor1 = create(:user, first_name: 'Alice', surname: 'Smith', user_type: UserType::ACADEMIC)
        requestor2 = create(:user, first_name: 'Bob', surname: 'Jones', user_type: UserType::ACADEMIC)

        AcademicAccess.create!(user: requestor1, cca: cca, team_role: team_role_student, assigned_by: requestor1)
        AcademicAccess.create!(user: requestor2, cca: cca, team_role: team_role_student, assigned_by: requestor2)

        create_completed_purchase(cca, requestor1, brief_description: 'Purchase by Alice')
        create_completed_purchase(cca, requestor2, brief_description: 'Purchase by Bob')

        get purchases_ccas_path, params: {
          q: { brief_description_or_requestor_surname_or_supplier_supplier_name_cont: 'Smith' }
        }

        expect(response.body).to include('Purchase by Alice')
        expect(response.body).not_to include('Purchase by Bob')
      end

      it 'searches by supplier name' do
        supplier1 = create(:supplier, supplier_name: 'Tech Corp')
        supplier2 = create(:supplier, supplier_name: 'Office Supplies Ltd')

        purchase1 = Purchase.create!(
          requestor: student,
          cca: cca,
          supplier: supplier1,
          budget: budget,
          brief_description: 'From Tech Corp',
          purpose: 'Test'
        )
        Item.create!(
          purchase: purchase1,
          description: 'Item',
          product_code: 'T1',
          product_url: 'https://example.com',
          quantity: 1,
          unit_cost: 10.0,
          vat_included: true,
          is_original_purchase: true,
        )

        purchase2 = Purchase.create!(
          requestor: student,
          cca: cca,
          supplier: supplier2,
          budget: budget,
          brief_description: 'From Office',
          purpose: 'Test'
        )
        Item.create!(
          purchase: purchase2,
          description: 'Item',
          product_code: 'O1',
          product_url: 'https://example.com',
          quantity: 1,
          unit_cost: 10.0,
          vat_included: true, is_original_purchase: true,
        )

        # Approve both
        safety_reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
        finance_reviewer = create(:user, :finance_coordinator, user_type: UserType::STAFF)

        [purchase1, purchase2].each do |p|
          p.submit!(user: student)
          p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
          p.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
          p.mark_ordered!(user: finance_reviewer)
        end

        get purchases_ccas_path, params: {
          q: { brief_description_or_requestor_surname_or_supplier_supplier_name_cont: 'Tech Corp' }
        }

        expect(response.body).to include('From Tech Corp')
        expect(response.body).not_to include('From Office')
      end
    end

    context 'with filter functionality' do
      before { login_as(student, scope: :user) }

      it 'filters by category' do
        purchase1 = create_completed_purchase(cca, student, brief_description: 'Computer Part')
        purchase2 = create_completed_purchase(cca, student, brief_description: 'Wiring Supply')

        item1 = purchase1.items.first
        item2 = purchase2.items.first

        ItemCategory.create!(item: item1, category: Category::ELECTRICAL, log_creator_id: student.id)
        ItemCategory.create!(item: item2, category: Category::WIRING, log_creator_id: student.id)

        get purchases_ccas_path, params: {
          q: { items_item_categories_category_in: [Category::ELECTRICAL] }
        }

        expect(response.body).to include('Computer Part')
        expect(response.body).not_to include('Wiring Supply')
      end

      it 'filters by trusted supplier status' do
        trusted_supplier = create(:supplier, trusted: true)
        untrusted_supplier = create(:supplier, trusted: false)

        purchase1 = Purchase.create!(
          requestor: student,
          cca: cca,
          supplier: trusted_supplier,
          budget: budget,
          brief_description: 'From Trusted',
          purpose: 'Test'
        )
        Item.create!(
          purchase: purchase1,
          description: 'Item',
          product_code: 'T1',
          product_url: 'https://example.com',
          quantity: 1,
          unit_cost: 10.0,
          vat_included: true,
          is_original_purchase: true
        )

        purchase2 = Purchase.create!(
          requestor: student,
          cca: cca,
          supplier: untrusted_supplier,
          budget: budget,
          brief_description: 'From Untrusted',
          purpose: 'Test'
        )
        Item.create!(
          purchase: purchase2,
          description: 'Item',
          product_code: 'U1',
          product_url: 'https://example.com',
          quantity: 1,
          unit_cost: 10.0,
          vat_included: true,
          is_original_purchase: true
        )

        # Approve both
        safety_reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
        finance_reviewer = create(:user, :finance_coordinator, user_type: UserType::STAFF)

        [purchase1, purchase2].each do |p|
          p.submit!(user: student)
          p.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: safety_reviewer, action: ReviewerAction::APPROVE)
          p.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance_reviewer, action: ReviewerAction::APPROVE)
          p.mark_ordered!(user: finance_reviewer)
        end

        get purchases_ccas_path, params: {
          q: { supplier_trusted_eq: 'true' }
        }

        expect(response.body).to include('From Trusted')
        expect(response.body).not_to include('From Untrusted')
      end
    end

    context 'with sorting functionality' do
      before { login_as(student, scope: :user) }

      it 'defaults to sorting by newest first' do
        create_completed_purchase(cca, student, brief_description: 'First Purchase')
        sleep(0.1)
        create_completed_purchase(cca, student, brief_description: 'Second Purchase')

        get purchases_ccas_path
        body = response.body
        first_index = body.index('Second Purchase')
        second_index = body.index('First Purchase')
        expect(first_index).to be < second_index if first_index && second_index
      end

      it 'supports custom sort options' do
        create_completed_purchase(cca, student, brief_description: 'Zebra Item')
        create_completed_purchase(cca, student, brief_description: 'Apple Item')

        get purchases_ccas_path, params: {
          q: { s: 'brief_description asc' }
        }

        expect(response).to have_http_status(:ok)
        body = response.body
        apple_index = body.index('Apple Item')
        zebra_index = body.index('Zebra Item')
        expect(apple_index).to be < zebra_index if apple_index && zebra_index
      end
    end

    context 'when unauthenticated user' do
      it 'redirects to login' do
        get purchases_ccas_path
        expect(response).to redirect_to(new_user_session_path).or have_http_status(:found)
      end
    end
  end
end
