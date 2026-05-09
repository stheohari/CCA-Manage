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
  describe 'F-006 authorisation' do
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
  describe 'F-047 PATCH /ccas/:cca_id/budgets/:id' do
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
  describe 'F-051 budgets form label/input pairing' do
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
end
