# frozen_string_literal: true

# == Schema Information
#
# Table name: budget_data
#
#  id         :bigint           not null, primary key
#  comment    :string
#  value      :decimal(, )      not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  budget_id  :bigint           not null
#  changer_id :bigint
#
# Indexes
#
#  index_budget_data_on_budget_id   (budget_id)
#  index_budget_data_on_changer_id  (changer_id)
#
# Foreign Keys
#
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (changer_id => users.id)
#
require 'rails_helper'

RSpec.describe BudgetDatum do
  let(:cca)  { create(:cca) }
  let(:user) { create(:user) }

  it 'belongs to a budget' do
    expect(described_class.reflect_on_association(:budget).macro).to eq(:belongs_to)
  end

  # BudgetDatum carries the canonical history; .ordered is the
  # one stable order callers can rely on for "most recent" semantics.
  describe '.ordered' do
    it 'returns rows ordered by id ascending so .last is the most recent' do
      budget = Budget.create_budget('500500', BudgetType::COST_CENTRE, cca.id, 100, user.id, nil)
      budget.update_budget(200, user.id, nil)
      budget.update_budget(300, user.id, nil)

      values = budget.budget_data.ordered.pluck(:value)
      expect(values).to eq([100, 200, 300].map { |v| BigDecimal(v) })
    end
  end

  # the BudgetDatum surface and the Budget surface must agree on
  # "the latest value" at every point in the budget's lifetime.
  describe 'agreement with Budget#current_value through multiple updates' do
    it 'matches Budget#current_value after each update_budget call' do
      budget = Budget.create_budget('500600', BudgetType::X_ACCOUNT, cca.id, 999, user.id, nil)
      expect(budget.budget_data.ordered.last.value).to eq(budget.current_value)

      [1000, 1234.56, 0].each do |new_value|
        budget.update_budget(new_value, user.id, nil)
        budget.reload
        expect(budget.budget_data.ordered.last.value).to eq(budget.current_value)
        expect(described_class.find(budget.budget_data_id).value).to eq(budget.current_value)
      end
    end
  end
end
