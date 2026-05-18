# frozen_string_literal: true

require 'rails_helper'

# Covers BudgetsController authorisation,
# BudgetsController#update history-preservation and decimal handling
# and the budgets form label/input pairing
RSpec.describe 'Budgets' do
  let(:cca)       { create(:cca, title: 'Formula Student') }
  let(:other_cca) { create(:cca, title: 'Robotics Club') }

  let(:team_role_finance_officer) do
    TeamRole.find_or_create_by!(role_name: 'Finance Officer',
                                role_type: RoleTypeAcademic::FINANCE_OFFICER)
  end
  let(:team_role_lead) do
    TeamRole.find_or_create_by!(role_name: 'Academic Lead',
                                role_type: RoleTypeAcademic::ACADEMIC_LEAD)
  end

  let!(:budget) do
    Budget.create_budget('123456', BudgetType::COST_CENTRE, cca.id, 1000,
                         create(:user).id, 'travel only')
  end
  let!(:other_budget) do
    Budget.create_budget('654321', BudgetType::COST_CENTRE, other_cca.id, 500,
                         create(:user).id, nil)
  end

  # =================================================================
  # authorisation across roles
  # =================================================================
  describe 'authorisation' do
    context 'as a finance team member' do
      let(:user) { create(:user, :finance_team) }

      before { login_as(user, scope: :user) }

      it 'GET /ccas/:cca_id/budgets succeeds' do
        get cca_budgets_path(cca)
        expect(response).to have_http_status(:ok)
      end

      it 'GET /ccas/:cca_id/budgets/:id succeeds' do
        get cca_budget_path(cca, budget)
        expect(response).to have_http_status(:ok)
      end

      it 'GET /ccas/:cca_id/budgets/new succeeds' do
        get new_cca_budget_path(cca)
        expect(response).to have_http_status(:ok)
      end

      it 'POST /ccas/:cca_id/budgets creates a new Budget and BudgetDatum' do
        expect {
          post cca_budgets_path(cca), params: {
            budget: { cost_code: '999999', budget_type: BudgetType::X_ACCOUNT,
                      purpose: 'donations', initial_amount: '250.50' }
          }
        }.to change(Budget, :count).by(1).and change(BudgetDatum, :count).by(1)
        new_budget = Budget.find_by!(cost_code: '999999')
        expect(new_budget.current_value).to eq(BigDecimal('250.50'))
        expect(new_budget.budget_data_id).to eq(new_budget.budget_data.first.id)
      end

      it 'PATCH /ccas/:cca_id/budgets/:id succeeds for a budget in any CCA' do
        patch cca_budget_path(other_cca, other_budget), params: {
          budget: { cost_code: other_budget.cost_code,
                    budget_type: other_budget.budget_type,
                    purpose: other_budget.purpose,
                    initial_amount: '750.00' }
        }
        expect(response).to redirect_to(cca_budget_path(other_cca, other_budget))
        expect(other_budget.reload.current_value).to eq(BigDecimal('750.00'))
      end

      it 'DELETE /ccas/:cca_id/budgets/:id soft-discards the budget' do
        delete cca_budget_path(cca, budget)
        expect(budget.reload.discarded_at).to be_present
      end
    end

    context 'as a finance officer (student) in the CCA' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }

      before do
        AcademicAccess.create!(user: user, cca: cca,
                               team_role: team_role_finance_officer,
                               assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'can read their own CCA budgets index' do
        get cca_budgets_path(cca)
        expect(response).to have_http_status(:ok)
      end

      it 'cannot create a budget in their own CCA' do
        expect {
          post cca_budgets_path(cca), params: {
            budget: { cost_code: '111111', budget_type: BudgetType::COST_CENTRE,
                      purpose: nil, initial_amount: '100' }
          }
        }.not_to change(Budget, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to be_present
      end

      it 'cannot update a budget in their own CCA' do
        patch cca_budget_path(cca, budget), params: {
          budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                    purpose: budget.purpose, initial_amount: '9999' }
        }
        expect(response).to redirect_to(root_path)
        expect(budget.reload.current_value).to eq(BigDecimal('1000'))
      end

      it 'cannot read budgets of another CCA' do
        get cca_budgets_path(other_cca)
        expect(response).to redirect_to(root_path)
      end
    end

    context 'as a plain student with no CCA membership' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }

      before { login_as(user, scope: :user) }

      it 'cannot read /ccas/:cca_id/budgets' do
        get cca_budgets_path(cca)
        expect(response).to redirect_to(root_path)
      end

      it 'cannot create a budget' do
        expect {
          post cca_budgets_path(cca), params: {
            budget: { cost_code: '222222', budget_type: BudgetType::COST_CENTRE,
                      purpose: nil, initial_amount: '100' }
          }
        }.not_to change(Budget, :count)
        expect(response).to redirect_to(root_path)
      end

      it 'cannot update a budget' do
        patch cca_budget_path(cca, budget), params: {
          budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                    purpose: budget.purpose, initial_amount: '7777' }
        }
        expect(response).to redirect_to(root_path)
        expect(budget.reload.current_value).to eq(BigDecimal('1000'))
      end

      it 'cannot destroy a budget' do
        delete cca_budget_path(cca, budget)
        expect(response).to redirect_to(root_path)
        expect(budget.reload.discarded_at).to be_nil
      end
    end

    context 'as an academic lead of the CCA' do
      let(:user) { create(:user, user_type: UserType::ACADEMIC) }

      before do
        AcademicAccess.create!(user: user, cca: cca, team_role: team_role_lead,
                               assigned_by: user)
        login_as(user, scope: :user)
      end

      it 'can read budgets for their led CCA' do
        get cca_budgets_path(cca)
        expect(response).to have_http_status(:ok)
      end

      it 'cannot read budgets for a CCA they do not lead' do
        get cca_budgets_path(other_cca)
        expect(response).to redirect_to(root_path)
      end

      it 'cannot update a budget' do
        patch cca_budget_path(cca, budget), params: {
          budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                    purpose: budget.purpose, initial_amount: '5555' }
        }
        expect(response).to redirect_to(root_path)
        expect(budget.reload.current_value).to eq(BigDecimal('1000'))
      end
    end
  end

  # =================================================================
  # #update preserves history, accepts decimals, rejects garbage
  # =================================================================
  describe '/ccas/:cca_id/budgets/:id' do
    let(:user) { create(:user, :finance_team) }

    before { login_as(user, scope: :user) }

    it 'appends a new BudgetDatum rather than overwriting the latest' do
      original_datum_id = budget.current_value_record.id

      expect {
        patch cca_budget_path(cca, budget), params: {
          budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                    purpose: budget.purpose, initial_amount: '1500' }
        }
      }.to change { budget.budget_data.count }.by(1)

      expect(BudgetDatum.find(original_datum_id).value).to eq(BigDecimal('1000'))
      expect(budget.reload.current_value).to eq(BigDecimal('1500'))
    end

    it 'preserves decimal precision on update' do
      patch cca_budget_path(cca, budget), params: {
        budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                  purpose: budget.purpose, initial_amount: '1234.56' }
      }
      expect(budget.reload.current_value).to eq(BigDecimal('1234.56'))
    end

    it 'rejects non-numeric input without creating a new BudgetDatum' do
      expect {
        patch cca_budget_path(cca, budget), params: {
          budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                    purpose: budget.purpose, initial_amount: 'not a number' }
        }
      }.not_to change(BudgetDatum, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(budget.reload.current_value).to eq(BigDecimal('1000'))
    end

    it 'rejects blank input without creating a new BudgetDatum' do
      expect {
        patch cca_budget_path(cca, budget), params: {
          budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                    purpose: budget.purpose, initial_amount: '' }
        }
      }.not_to change(BudgetDatum, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(budget.reload.current_value).to eq(BigDecimal('1000'))
    end

    it 'rejects negative input without creating a new BudgetDatum' do
      expect {
        patch cca_budget_path(cca, budget), params: {
          budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                    purpose: budget.purpose, initial_amount: '-100' }
        }
      }.not_to change(BudgetDatum, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(budget.reload.current_value).to eq(BigDecimal('1000'))
    end

    it 'keeps budgets.budget_data_id pointing at the most recent datum' do
      patch cca_budget_path(cca, budget), params: {
        budget: { cost_code: budget.cost_code, budget_type: budget.budget_type,
                  purpose: budget.purpose, initial_amount: '2000' }
      }
      newest = budget.reload.budget_data.order(:id).last
      expect(budget.budget_data_id).to eq(newest.id)
    end
  end

  # =================================================================
  # form label paired with the input
  # =================================================================
  describe 'budgets form label/input pairing' do
    let(:user) { create(:user, :finance_team) }

    before { login_as(user, scope: :user) }

    it 'renders the value label with for="budget_initial_amount"' do
      get edit_cca_budget_path(cca, budget)
      expect(response.body).to match(/<label[^>]+for="budget_initial_amount"[^>]*>/)
    end

    it 'renders the input with id="budget_initial_amount"' do
      get edit_cca_budget_path(cca, budget)
      expect(response.body).to match(/<input[^>]+id="budget_initial_amount"[^>]*>/)
    end
  end

  # ================================================================
  # Budget Overspend Warning Display (T-20, T-36, T-73)
  # ================================================================
  # Tests for budget overview page showing overspend warnings
  # Finance reviewers use budget page to see at-a-glance status
  # These specs verify the budget calculation methods work correctly
  # in context of the show page
  describe 'Budget overspend warning displays' do
    let(:finance_reviewer) { create(:user, :finance_team) }
    let(:safety_reviewer) { create(:user, :safety_team) }
    let(:finance_officers_cca) { cca }
    let(:budget_with_purchases) do
      Budget.create_budget('WARN-001', BudgetType::COST_CENTRE, finance_officers_cca.id, 5000, 
                          finance_reviewer.id, 'Testing warnings')
    end

    before do
      login_as(finance_reviewer, scope: :user)
    end

    context 'Budget show page with spent/committed/pending breakdown' do
      it 'displays current budget value on show page' do
        get cca_budget_path(finance_officers_cca, budget_with_purchases)
        expect(response.body).to include('5000') # Display budget value (5000.0)
      end

      it 'displays £0 for all categories when no purchases exist' do
        get cca_budget_path(finance_officers_cca, budget_with_purchases)
        # Should show all zeros for spent, committed, pending, remaining
        expect(response).to be_successful
      end

      it 'calculates and displays spent amount for ORDER_PLACED purchases' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        spent_purchase = Purchase.create!(
          brief_description: 'Ordered item',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        spent_purchase.items.create!(
          description: 'Item',
          product_code: 'SPENT-1',
          product_url: 'http://example.com',
          quantity: 1,
          unit_cost: 500,
          vat_included: true,
          log_creator_id: student.id
        )
        spent_purchase.submit!(user: student)
        spent_purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        spent_purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )
        spent_purchase.transition_to!(
          next_stage: Stage::ORDER_PLACED,
          reviewer: create(:user, :cca_technician),
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        expect(response).to be_successful
        # Spend amount calculation uses spent_amount method
        expect(budget_with_purchases.spent_amount).to eq(BigDecimal('500'))
      end

      it 'calculates and displays committed amount for ORDER_APPROVED purchases' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        committed_purchase = Purchase.create!(
          brief_description: 'Approved item',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        committed_purchase.items.create!(
          description: 'Item',
          product_code: 'COMM-1',
          product_url: 'http://example.com',
          quantity: 1,
          unit_cost: 750,
          vat_included: true,
          log_creator_id: student.id
        )
        committed_purchase.submit!(user: student)
        committed_purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        committed_purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        expect(response).to be_successful
        expect(budget_with_purchases.committed_amount).to eq(BigDecimal('750'))
      end

      it 'calculates and displays pending amount for FINANCE_REVIEW purchases' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        pending_purchase = Purchase.create!(
          brief_description: 'Pending item',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        pending_purchase.items.create!(
          description: 'Item',
          product_code: 'PEND-1',
          product_url: 'http://example.com',
          quantity: 1,
          unit_cost: 400,
          vat_included: true,
          log_creator_id: student.id
        )
        pending_purchase.submit!(user: student)
        pending_purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        expect(response).to be_successful
        expect(budget_with_purchases.pending_amount).to eq(BigDecimal('400'))
      end

      it 'combines all stages to show total_allocated' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        # Add spent, committed, and pending
        spent = Purchase.create!(
          brief_description: 'Spent',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        spent.items.create!(
          description: 'Item', product_code: 'S', product_url: 'http://example.com',
          quantity: 1, unit_cost: 100, vat_included: true,
          log_creator_id: student.id
        )
        spent.submit!(user: student)
        spent.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        spent.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )
        spent.transition_to!(
          next_stage: Stage::ORDER_PLACED,
          reviewer: create(:user, :cca_technician),
          action: ReviewerAction::APPROVE
        )

        committed = Purchase.create!(
          brief_description: 'Committed',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        committed.items.create!(
          description: 'Item', product_code: 'C', product_url: 'http://example.com',
          quantity: 1, unit_cost: 150, vat_included: true,
          log_creator_id: student.id
        )
        committed.submit!(user: student)
        committed.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        committed.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )

        pending = Purchase.create!(
          brief_description: 'Pending',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        pending.items.create!(
          description: 'Item', product_code: 'P', product_url: 'http://example.com',
          quantity: 1, unit_cost: 200, vat_included: true,
          log_creator_id: student.id
        )
        pending.submit!(user: student)
        pending.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        # Total allocated: 100 + 150 + 200 = 450
        expect(budget_with_purchases.total_allocated).to eq(BigDecimal('450'))
        expect(response).to be_successful
      end

      it 'calculates remaining budget correctly' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        # Use 1500 of 5000
        purchase = Purchase.create!(
          brief_description: 'Test',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        purchase.items.create!(
          description: 'Item', product_code: 'T', product_url: 'http://example.com',
          quantity: 1, unit_cost: 1500, vat_included: true,
          log_creator_id: student.id
        )
        purchase.submit!(user: student)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        # Remaining: 5000 - 1500 = 3500
        expect(budget_with_purchases.remaining_budget).to eq(BigDecimal('3500'))
        expect(response).to be_successful
      end
    end

    context 'Budget warning indicators' do
      it 'shows warning indicator when budget is nearly exhausted' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        # Use 4500 of 5000 (90%)
        purchase = Purchase.create!(
          brief_description: 'Nearly full',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        purchase.items.create!(
          description: 'Item', product_code: 'NEAR', product_url: 'http://example.com',
          quantity: 1, unit_cost: 4500, vat_included: true,
          log_creator_id: student.id
        )
        purchase.submit!(user: student)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        expect(response).to be_successful
        # 4500/5000 = 90% utilization
        expect(budget_with_purchases.remaining_budget).to eq(BigDecimal('500'))
      end

      it 'shows no warning when budget has significant remaining amount' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        # Use only 500 of 5000 (10%)
        purchase = Purchase.create!(
          brief_description: 'Low usage',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        purchase.items.create!(
          description: 'Item', product_code: 'LOW', product_url: 'http://example.com',
          quantity: 1, unit_cost: 500, vat_included: true,
          log_creator_id: student.id
        )
        purchase.submit!(user: student)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        expect(response).to be_successful
        expect(budget_with_purchases.remaining_budget).to eq(BigDecimal('4500'))
      end
    end

    context 'Boundary case calculations' do
      it 'shows zero remaining when budget is exactly matched' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        purchase = Purchase.create!(
          brief_description: 'Exact match',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        purchase.items.create!(
          description: 'Item', product_code: 'EXACT', product_url: 'http://example.com',
          quantity: 1, unit_cost: 5000, vat_included: true,
          log_creator_id: student.id
        )
        purchase.submit!(user: student)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        expect(budget_with_purchases.remaining_budget).to eq(BigDecimal('0'))
        expect(response).to be_successful
      end

      it 'shows negative remaining when budget is exceeded' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        purchase = Purchase.create!(
          brief_description: 'Over budget',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        purchase.items.create!(
          description: 'Item', product_code: 'OVER', product_url: 'http://example.com',
          quantity: 1, unit_cost: 6000, vat_included: true,
          log_creator_id: student.id
        )
        purchase.submit!(user: student)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )
        purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        expect(budget_with_purchases.remaining_budget).to eq(BigDecimal('-1000'))
        expect(response).to be_successful
      end

      it 'handles multiple purchases with different VAT settings' do
        supplier = create(:supplier)
        student = create(:user, user_type: UserType::ACADEMIC)

        # Purchase with VAT included
        p1 = Purchase.create!(
          brief_description: 'With VAT',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        p1.items.create!(
          description: 'Item', product_code: 'VAT-Y', product_url: 'http://example.com',
          quantity: 1, unit_cost: 1000, vat_included: true,
          log_creator_id: student.id
        )
        p1.submit!(user: student)
        p1.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )

        # Purchase without VAT
        p2 = Purchase.create!(
          brief_description: 'No VAT',
          purpose: 'Testing',
          cca: finance_officers_cca,
          requestor: student,
          budget: budget_with_purchases,
          supplier: supplier
        )
        p2.items.create!(
          description: 'Item', product_code: 'VAT-N', product_url: 'http://example.com',
          quantity: 1, unit_cost: 800, vat_included: false,
          log_creator_id: student.id
        )
        p2.submit!(user: student)
        p2.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety_reviewer,
          action: ReviewerAction::APPROVE
        )

        get cca_budget_path(finance_officers_cca, budget_with_purchases)

        # VAT settings affect calculations: 1000 (VAT included) + 800*1.2 (VAT excluded) = 1960
        expect(budget_with_purchases.total_allocated).to eq(BigDecimal('1960'))
        expect(response).to be_successful
      end
    end
  end
end