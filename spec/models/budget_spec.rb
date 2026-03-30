# frozen_string_literal: true

# == Schema Information
#
# Table name: budgets
#
#  id             :bigint           not null, primary key
#  budget_type    :string           not null
#  cost_code      :string           not null
#  discarded_at   :datetime
#  purpose        :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  budget_data_id :bigint
#  cca_id         :bigint           not null
#
# Indexes
#
#  index_budgets_on_budget_data_id  (budget_data_id)
#  index_budgets_on_cca_id          (cca_id)
#  index_budgets_on_cost_code       (cost_code) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (budget_data_id => budget_data.id)
#  fk_rails_...  (cca_id => ccas.id)
#
require 'rails_helper'

RSpec.describe Budget, type: :model do
  it 'creates a single budget' do
    cca = create(:cca)
    user = create(:user)
    Budget.create_budget(
      'super_cool_code', BudgetType::X_ACCOUNT, cca.id, 0.0, user.id, ''
    )
    expect(Budget.count).to eq(1)
  end

  it 'makes sure budget creation adds a budget data' do
    cca = create(:cca)
    user = create(:user)
    Budget.create_budget(
      'super_cool_code', BudgetType::X_ACCOUNT, cca.id, 0, user.id, ''
    )
    expect(BudgetDatum.count).to eq(1)
  end

  it 'makes sure update_budget adds another budget data' do
    cca = create(:cca)
    user = create(:user)
    budget = Budget.create_budget(
      'super_cool_code', BudgetType::X_ACCOUNT, cca.id, 0, user.id, ''
    )
    budget.update_budget(100, user.id, nil)
    expect(BudgetDatum.count).to eq(2)
  end
end
