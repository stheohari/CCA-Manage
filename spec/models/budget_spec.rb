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
  let(:cca)  { create(:cca) }
  let(:user) { create(:user) }

  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build(:budget, cca: cca)).to be_valid
    end

    it 'requires cost_code' do
      b = build(:budget, cca: cca, cost_code: nil)
      expect(b).not_to be_valid
      expect(b.errors[:cost_code]).to include("can't be blank")
    end

    it 'requires cost_code to be unique' do
      create(:budget, cca: cca, cost_code: '123456')
      b = build(:budget, cca: cca, cost_code: '123456')
      expect(b).not_to be_valid
      expect(b.errors[:cost_code]).to include('has already been taken')
    end

    it 'requires budget_type' do
      b = build(:budget, cca: cca, budget_type: nil)
      expect(b).not_to be_valid
      expect(b.errors[:budget_type]).to include("can't be blank")
    end

    it 'accepts cost_centre and x_account budget_type' do
      expect(build(:budget, cca: cca, budget_type: BudgetType::COST_CENTRE)).to be_valid
      expect(build(:budget, cca: cca, budget_type: BudgetType::X_ACCOUNT)).to be_valid
    end

    it 'rejects a budget_type not in the BudgetType enum' do
      b = build(:budget, cca: cca, budget_type: 'not_a_real_type')
      expect(b).not_to be_valid
      expect(b.errors[:budget_type]).to include('is not included in the list')
    end
  end

  describe 'associations' do
    it 'belongs to a cca' do
      expect(described_class.reflect_on_association(:cca).macro).to eq(:belongs_to)
    end

    it 'has many budget_data' do
      expect(described_class.reflect_on_association(:budget_data).macro).to eq(:has_many)
    end

    it 'has many purchases' do
      expect(described_class.reflect_on_association(:purchases).macro).to eq(:has_many)
    end
  end

  describe 'scopes' do
    let!(:active)    { create(:budget, cca: cca) }
    let!(:discarded) { create(:budget, cca: cca).tap(&:destroy) }

    it '.active excludes discarded' do
      expect(described_class.active).to include(active)
      expect(described_class.active).not_to include(discarded)
    end

    it '.discarded includes only discarded' do
      expect(described_class.discarded).to include(discarded)
      expect(described_class.discarded).not_to include(active)
    end
  end

  describe 'soft-delete' do
    it '#destroy sets discarded_at' do
      b = create(:budget, cca: cca)
      b.destroy
      expect(b.reload.discarded_at).to be_present
    end
  end

  describe '#update_budget' do
    it 'creates a new BudgetDatum linked to the budget with the right value, comment and changer' do
      budget = create(:budget, cca: cca)
      expect {
        budget.update_budget(500, user.id, 'topped up')
      }.to change(BudgetDatum, :count).by(1)

      latest = BudgetDatum.order(:created_at).last
      expect(latest.budget_id).to eq(budget.id)
      expect(latest.value).to    eq(500)
      expect(latest.comment).to  eq('topped up')
      expect(latest.changer_id).to eq(user.id)
    end

    # When we update a budget, budget_data_id should always point to the newest
    # entry. That way, everything reads the same current value—whether they're
    # hitting the database via the FK (like the dashboard does) or using the
    # new reader method.
    it 'advances budget_data_id to the freshly created BudgetDatum' do
      budget = described_class.create_budget('100100', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      original_fk = budget.budget_data_id

      budget.update_budget(2500, user.id, 'topped up')

      newest = budget.budget_data.order(:id).last
      expect(budget.reload.budget_data_id).to eq(newest.id)
      expect(budget.budget_data_id).not_to eq(original_fk)
    end
  end

  # Every budget has one "right now" value—the most recent entry in its history.
  # We expose that through #current_value (the number), #current_value_record
  # (the actual entry), and .with_current_value (a helper to avoid N+1 queries).
  describe '#current_value (REQ-29 canonical reader)' do
    it 'returns BigDecimal(0) when the budget has no data rows' do
      budget = create(:budget, cca: cca)
      expect(budget.current_value).to eq(BigDecimal('0'))
      expect(budget.current_value_record).to be_nil
    end

    it 'returns the initial amount immediately after create_budget' do
      budget = described_class.create_budget('200200', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      expect(budget.current_value).to eq(1000)
    end

    it 'returns the most recent value after multiple update_budget calls' do
      budget = described_class.create_budget('200201', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      budget.update_budget(1500,    user.id, 'topped up')
      budget.update_budget(1234.56, user.id, 'second top-up')

      expect(budget.reload.current_value).to eq(BigDecimal('1234.56'))
    end

    it 'agrees with the budget_data_id FK and with budget_data.order(:id).last' do
      budget = described_class.create_budget('200202', BudgetType::X_ACCOUNT, cca.id, 500, user.id, nil)
      budget.update_budget(750.25, user.id, 'topped up')

      via_canonical_method = budget.reload.current_value
      via_canonical_record = budget.current_value_record.value
      via_fk               = BudgetDatum.find(budget.budget_data_id).value
      via_ordered_assoc    = budget.budget_data.order(:id).last.value

      expect(via_canonical_method).to eq(BigDecimal('750.25'))
      expect(via_canonical_method).to eq(via_canonical_record)
      expect(via_canonical_method).to eq(via_fk)
      expect(via_canonical_method).to eq(via_ordered_assoc)
    end
  end

  describe '.with_current_value (preload helper)' do
    it 'returns budgets and lets each one answer current_value without a per-budget query' do
      first  = described_class.create_budget('300300', BudgetType::COST_CENTRE, cca.id, 100, user.id, nil)
      second = described_class.create_budget('300301', BudgetType::X_ACCOUNT,   cca.id, 200, user.id, nil)
      first.update_budget(150, user.id, nil)
      second.update_budget(250, user.id, nil)

      budgets = described_class.with_current_value.where(id: [first.id, second.id]).to_a
      values  = budgets.map(&:current_value)

      expect(values).to contain_exactly(BigDecimal('150'), BigDecimal('250'))
    end
  end

  # The decorator needs to behave the same way as the model—if someone calls
  # budget.decorate.current_value in a view, they should get the exact same
  # answer as calling it on the model itself.
  describe 'BudgetDecorator surface alignment' do
    it 'budget.decorate.current_value matches Budget#current_value' do
      budget = described_class.create_budget('400400', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      budget.update_budget(2000, user.id, nil)

      decorated = budget.decorate
      expect(decorated.current_value).to eq(budget.reload.current_value)
      expect(decorated.current_value).to eq(BigDecimal('2000'))
    end
  end

  describe '.create_budget' do
    it 'creates one Budget and one linked BudgetDatum' do
      expect {
        described_class.create_budget('654321', BudgetType::COST_CENTRE, cca.id, 1000, user.id, 'travel only')
      }.to change(described_class, :count).by(1).and change(BudgetDatum, :count).by(1)
    end

    it 'wires budget_data_id on the returned budget' do
      budget = described_class.create_budget('777777', BudgetType::X_ACCOUNT, cca.id, 0, user.id, nil)
      expect(budget.budget_data_id).to be_present
      expect(BudgetDatum.find(budget.budget_data_id).value).to eq(0)
    end

    it 'persists purpose and budget_type on the new budget' do
      budget = described_class.create_budget('888888', BudgetType::X_ACCOUNT, cca.id, 250, user.id, 'competitions only')
      expect(budget.purpose).to     eq('competitions only')
      expect(budget.budget_type).to eq(BudgetType::X_ACCOUNT)
    end
  end
end
