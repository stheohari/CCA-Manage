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

  # REQ-73 Budget overspend warning methods
  describe '#spent_amount' do
    it 'returns 0 when there are no purchases' do
      budget = create(:budget, cca: cca)
      expect(budget.spent_amount).to eq(BigDecimal('0'))
    end

    it 'sums ORDER_PLACED purchases only' do
      budget = create(:budget, cca: cca)
      supplier = create(:supplier)

      placed_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      placed_purchase.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                                   quantity: 2, unit_cost: 50, vat_included: true, log_creator_id: user.id)
      create_approval_step(placed_purchase, Stage::ORDER_PLACED)

      pending_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      pending_purchase.items.create!(description: 'Item2', product_code: 'CODE2', product_url: 'http://example.com',
                                    quantity: 1, unit_cost: 100, vat_included: true, log_creator_id: user.id)
      create_approval_step(pending_purchase, Stage::MEE_FINANCE_REVIEW)

      expect(budget.spent_amount).to eq(BigDecimal('100')) # 2 * 50
    end

    it 'applies VAT multiplier correctly' do
      budget = create(:budget, cca: cca)
      supplier = create(:supplier)

      purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      purchase.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                           quantity: 1, unit_cost: 100, vat_included: false, log_creator_id: user.id)
      create_approval_step(purchase, Stage::ORDER_PLACED)

      expect(budget.spent_amount).to eq(BigDecimal('120')) # 100 * 1.2
    end
  end

  describe '#committed_amount' do
    it 'returns 0 when there are no committed purchases' do
      budget = create(:budget, cca: cca)
      expect(budget.committed_amount).to eq(BigDecimal('0'))
    end

    it 'sums ORDER_APPROVED purchases only' do
      budget = create(:budget, cca: cca)
      supplier = create(:supplier)

      approved_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      approved_purchase.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                                     quantity: 3, unit_cost: 25, vat_included: true, log_creator_id: user.id)
      create_approval_step(approved_purchase, Stage::ORDER_APPROVED)

      pending_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      pending_purchase.items.create!(description: 'Item2', product_code: 'CODE2', product_url: 'http://example.com',
                                    quantity: 2, unit_cost: 50, vat_included: true, log_creator_id: user.id)
      create_approval_step(pending_purchase, Stage::MEE_FINANCE_REVIEW)

      expect(budget.committed_amount).to eq(BigDecimal('75')) # 3 * 25
    end
  end

  describe '#pending_amount' do
    it 'returns 0 when there are no pending purchases' do
      budget = create(:budget, cca: cca)
      expect(budget.pending_amount).to eq(BigDecimal('0'))
    end

    it 'sums purchases in REQUESTED, MEE_SAFETY_REVIEW, and MEE_FINANCE_REVIEW stages' do
      budget = create(:budget, cca: cca)
      supplier = create(:supplier)

      # REQUESTED
      req_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      req_purchase.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                                quantity: 1, unit_cost: 100, vat_included: true, log_creator_id: user.id)
      create_approval_step(req_purchase, Stage::REQUESTED)

      # MEE_SAFETY_REVIEW
      safety_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      safety_purchase.items.create!(description: 'Item2', product_code: 'CODE2', product_url: 'http://example.com',
                                   quantity: 2, unit_cost: 50, vat_included: true, log_creator_id: user.id)
      create_approval_step(safety_purchase, Stage::MEE_SAFETY_REVIEW)

      # MEE_FINANCE_REVIEW
      finance_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      finance_purchase.items.create!(description: 'Item3', product_code: 'CODE3', product_url: 'http://example.com',
                                    quantity: 1, unit_cost: 30, vat_included: true, log_creator_id: user.id)
      create_approval_step(finance_purchase, Stage::MEE_FINANCE_REVIEW)

      expect(budget.pending_amount).to eq(BigDecimal('230')) # 100 + 100 + 30
    end
  end

  describe '#remaining_budget' do
    it 'returns current_value when there are no purchases' do
      budget = described_class.create_budget('999999', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      expect(budget.remaining_budget).to eq(BigDecimal('1000'))
    end

    it 'calculates remaining as current_value minus all allocated amounts' do
      budget = described_class.create_budget('100100', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      supplier = create(:supplier)

      # Spent: 100
      spent_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      spent_purchase.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                                  quantity: 1, unit_cost: 100, vat_included: true, log_creator_id: user.id)
      create_approval_step(spent_purchase, Stage::ORDER_PLACED)

      # Committed: 150
      committed_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      committed_purchase.items.create!(description: 'Item2', product_code: 'CODE2', product_url: 'http://example.com',
                                      quantity: 3, unit_cost: 50, vat_included: true, log_creator_id: user.id)
      create_approval_step(committed_purchase, Stage::ORDER_APPROVED)

      # Pending: 200
      pending_purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      pending_purchase.items.create!(description: 'Item3', product_code: 'CODE3', product_url: 'http://example.com',
                                    quantity: 2, unit_cost: 100, vat_included: true, log_creator_id: user.id)
      create_approval_step(pending_purchase, Stage::MEE_FINANCE_REVIEW)

      # remaining = 1000 - (100 + 150 + 200) = 550
      expect(budget.remaining_budget).to eq(BigDecimal('550'))
    end
  end

  describe '#would_overspend?' do
    it 'returns nil when purchase would fit' do
      budget = described_class.create_budget('100101', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      expect(budget.would_overspend?(100)).to be_nil
    end

    it 'returns overage amount when purchase would exceed budget' do
      budget = described_class.create_budget('100102', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      supplier = create(:supplier)

      # 900 already spent
      purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      purchase.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                           quantity: 1, unit_cost: 900, vat_included: true, log_creator_id: user.id)
      create_approval_step(purchase, Stage::ORDER_PLACED)

      # Trying to add 200 more would exceed by 100
      overage = budget.would_overspend?(200)
      expect(overage).to eq(BigDecimal('100'))
    end

    it 'handles boundary case where purchase exactly fits' do
      budget = described_class.create_budget('100103', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      supplier = create(:supplier)

      purchase = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      purchase.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                           quantity: 1, unit_cost: 500, vat_included: true, log_creator_id: user.id)
      create_approval_step(purchase, Stage::ORDER_PLACED)

      # Remaining is 500, adding 500 should not overspend
      expect(budget.would_overspend?(500)).to be_nil
    end

    it 'returns nil for zero budgets when purchase is zero' do
      budget = described_class.create_budget('100104', BudgetType::COST_CENTRE, cca.id, 0, user.id, nil)
      expect(budget.would_overspend?(0)).to be_nil
    end

    it 'returns overage for zero budgets when purchase is positive' do
      budget = described_class.create_budget('100105', BudgetType::COST_CENTRE, cca.id, 0, user.id, nil)
      overage = budget.would_overspend?(100)
      expect(overage).to eq(BigDecimal('100'))
    end
  end

  describe '#other_pending_requests' do
    it 'returns empty result when there is plenty of space' do
      budget = described_class.create_budget('100106', BudgetType::COST_CENTRE, cca.id, 10000, user.id, nil)
      result = budget.other_pending_requests(100)
      expect(result).to eq({ count: 0, total: BigDecimal('0') })
    end

    it 'identifies pending requests that would not fit after committing a purchase' do
      budget = described_class.create_budget('100107', BudgetType::COST_CENTRE, cca.id, 500, user.id, nil)
      supplier = create(:supplier)

      # Add only one large pending request
      pending_1 = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      pending_1.items.create!(description: 'Item', product_code: 'CODE', product_url: 'http://example.com',
                            quantity: 1, unit_cost: 300, vat_included: true, log_creator_id: user.id)
      create_approval_step(pending_1, Stage::MEE_FINANCE_REVIEW)

      # If we commit a 250 purchase, remaining would be 250
      # pending_1 (300) does not fit (300 > 250)
      result = budget.other_pending_requests(250)
      expect(result[:count]).to be >= 1
      expect(result[:total]).to be >= BigDecimal('300')
    end

    it 'returns count and total of affected pending requests' do
      budget = described_class.create_budget('100108', BudgetType::COST_CENTRE, cca.id, 1000, user.id, nil)
      supplier = create(:supplier)

      # Add 3 pending requests
      (1..3).each do |i|
        pending = create(:purchase, budget: budget, supplier: supplier, cca: cca)
        pending.items.create!(description: "Item#{i}", product_code: "CODE#{i}", product_url: 'http://example.com',
                            quantity: 1, unit_cost: 150, vat_included: true, log_creator_id: user.id)
        create_approval_step(pending, Stage::MEE_FINANCE_REVIEW)
      end

      # Remaining after committing 800 is 200
      # All 3 pending requests (150 each) would not fit in 200
      result = budget.other_pending_requests(800)
      expect(result[:count]).to eq(3)
      expect(result[:total]).to eq(BigDecimal('450'))
    end
  end

  describe '#other_pending_requests excluding the purchase under review' do
    it 'does not count the excluded purchase among affected requests' do
      budget = described_class.create_budget('100200', BudgetType::COST_CENTRE, cca.id, 500, user.id, nil)
      supplier = create(:supplier)

      being_reviewed = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      being_reviewed.items.create!(description: 'A', product_code: 'A', product_url: 'http://example.com',
                                   quantity: 1, unit_cost: 300, vat_included: true, log_creator_id: user.id)
      create_approval_step(being_reviewed, Stage::MEE_FINANCE_REVIEW)

      other_pending = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      other_pending.items.create!(description: 'B', product_code: 'B', product_url: 'http://example.com',
                                  quantity: 1, unit_cost: 300, vat_included: true, log_creator_id: user.id)
      create_approval_step(other_pending, Stage::MEE_FINANCE_REVIEW)

      result = budget.other_pending_requests(being_reviewed.total_cost, being_reviewed)

      expect(result[:count]).to eq(1)
      expect(result[:total]).to eq(other_pending.total_cost)
    end

    it 'counts more when nothing is excluded (guards the .except no-op bug)' do
      budget = described_class.create_budget('100201', BudgetType::COST_CENTRE, cca.id, 500, user.id, nil)
      supplier = create(:supplier)

      being_reviewed = create(:purchase, budget: budget, supplier: supplier, cca: cca)
      being_reviewed.items.create!(description: 'A', product_code: 'A', product_url: 'http://example.com',
                                   quantity: 1, unit_cost: 300, vat_included: true, log_creator_id: user.id)
      create_approval_step(being_reviewed, Stage::MEE_FINANCE_REVIEW)

      without_exclusion = budget.other_pending_requests(being_reviewed.total_cost)
      with_exclusion    = budget.other_pending_requests(being_reviewed.total_cost, being_reviewed)

      expect(without_exclusion[:count]).to be > with_exclusion[:count]
    end
  end

  # Helper to create an approval step for a purchase
  def create_approval_step(purchase, stage)
    step = ApprovalStep.create!(purchase: purchase, stage: stage)
    purchase.update!(approval_step_id: step.id)
  end
end
