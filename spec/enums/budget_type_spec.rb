# frozen_string_literal: true

RSpec.describe 'BUDGET_TYPE' do
  before do
    # Do nothing
  end

  after do
    # Do nothing
  end

  context 'budget type enum functionality' do
    require_relative '../../app/enums/budget_type'

    it 'can access an enum value' do
      cost_centre = BudgetType::COST_CENTRE
      expect(cost_centre).to eq('cost_centre')
    end

    it 'can recognise a valid value' do
      expect(BudgetType.valid?('cost_centre')).to be true
      expect(BudgetType.valid?('x_account')).to be true
    end

    it 'can recognise an invalid value' do
      expect(BudgetType.valid?('bank account')).to be false
      expect(BudgetType.valid?('trust account')).to be false
      expect(BudgetType.valid?('my wallet')).to be false
    end

    it 'can convert from symbol to string' do
      expect(BudgetType.from_symbol(:cost_centre)).to eq('cost_centre')
      expect(BudgetType.from_symbol(:x_account)).to eq('x_account')
    end

    it 'can convert from string to symbol' do
      expect(BudgetType.to_symbol('cost_centre')).to eq(:cost_centre)
      expect(BudgetType.to_symbol('x_account')).to eq(:x_account)
    end

    it 'can humanise an ugly database value' do
      expect(BudgetType.humanise(:cost_centre)).to eq('Cost Centre')
      expect(BudgetType.humanise(:x_account)).to eq('X Account')
    end
  end
end
