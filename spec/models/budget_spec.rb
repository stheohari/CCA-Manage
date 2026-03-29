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

RSpec.describe Budget do
  it 'creates a single budget' do
    cca = Cca.create!(
      title: 'CCA 1',
      description: 'This is a CCA',
      risk_assessment_url: 'does not matter'
    )
    described_class.create_budget(
      'super_cool_code', 'x_code', cca.id, 0.0, nil, ''
    )

    expect(described_class.count).to eq(1)
  end

  it 'makes sure budget creation adds a budget data' do
    cca = Cca.create!(
      title: 'CCA 1',
      description: 'This is a CCA',
      risk_assessment_url: 'does not matter'
    )
    described_class.create_budget(
      'super_cool_code', 'x_code', cca.id, 0, nil, ''
    )

    expect(BudgetDatum.count).to eq(1)
  end

  it 'makes sure budget creation adds a budget data' do
    cca = Cca.create!(
      title: 'CCA 1',
      description: 'This is a CCA',
      risk_assessment_url: 'does not matter'
    )
    budget = described_class.create_budget(
      'super_cool_code', 'x_code', cca.id, 0, nil, ''
    )
    budget.update_budget(100, nil, nil)
    expect(BudgetDatum.count).to eq(2)
  end
end
