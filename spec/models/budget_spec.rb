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
  let(:cca) { create(:cca) }
  let(:user) { create(:user) }

  it 'belongs to a cca' do
    expect(described_class.reflect_on_association(:cca).macro).to eq(:belongs_to)
  end

  it 'has many budget_data' do
    expect(described_class.reflect_on_association(:budget_data).macro).to eq(:has_many)
  end

  it 'has many purchases' do
    expect(described_class.reflect_on_association(:purchases).macro).to eq(:has_many)
  end

  it 'soft deletes with discarded_at' do
    budget = create(:budget, cca: cca)
    budget.destroy
    expect(budget.reload.discarded_at).to be_present
  end

  describe '#update_budget' do
    it 'creates a new budget datum' do
      budget = create(:budget, cca: cca)
      expect { budget.update_budget(500.0, user.id, 'Updated') }.to change(BudgetDatum, :count).by(1)
    end
  end

  describe '.create_budget' do
    it 'creates a budget with initial budget data' do
      budget = Budget.create_budget('X001', 'cost_centre', cca.id, 1000.0, user.id, 'Research')
      expect(budget).to be_persisted
      expect(budget.budget_data.count).to eq(1)
      expect(budget.budget_data.first.value).to eq(1000.0)
    end
  end

  describe 'scopes' do
    it '.active returns non-discarded budgets' do
      active = create(:budget, cca: cca)
      discarded = create(:budget, cca: cca)
      discarded.destroy
      expect(Budget.active).to include(active)
      expect(Budget.active).not_to include(discarded)
    end
  end
end
