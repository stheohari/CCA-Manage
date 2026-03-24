# == Schema Information
#
# Table name: purchases
#
#  id                  :bigint           not null, primary key
#  brief_description   :string           not null
#  purpose             :string           not null
#  risk_assessment_url :string
#  technical_file_url  :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  approval_step_id    :bigint
#  budget_id           :bigint           not null
#  cca_id              :bigint           not null
#  requestor_id        :bigint           not null
#  supplier_id         :bigint           not null
#
# Indexes
#
#  index_purchases_on_approval_step_id  (approval_step_id)
#  index_purchases_on_budget_id         (budget_id)
#  index_purchases_on_cca_id            (cca_id)
#  index_purchases_on_requestor_id      (requestor_id)
#  index_purchases_on_supplier_id       (supplier_id)
#
# Foreign Keys
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#
require 'rails_helper'

RSpec.describe Purchase, type: :model do
  let(:user) { create(:user, user_type: UserType::ACADEMIC) }
  let(:cca) { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }

  it 'creates a purchase' do
    purchase = Purchase.create!(brief_description: "Test", purpose: "Testing", cca: cca, requestor: user, budget: budget, supplier: supplier)
    expect(Purchase.count).to eq(1)
  end

  it 'belongs to a cca' do
    expect(described_class.reflect_on_association(:cca).macro).to eq(:belongs_to)
  end

  it 'belongs to a supplier' do
    expect(described_class.reflect_on_association(:supplier).macro).to eq(:belongs_to)
  end

  it 'belongs to a budget' do
    expect(described_class.reflect_on_association(:budget).macro).to eq(:belongs_to)
  end

  it 'belongs to a requestor' do
    expect(described_class.reflect_on_association(:requestor).macro).to eq(:belongs_to)
  end

  it 'has many items' do
    expect(described_class.reflect_on_association(:items).macro).to eq(:has_many)
  end

  it 'has many approval_steps' do
    expect(described_class.reflect_on_association(:approval_steps).macro).to eq(:has_many)
  end

  it 'has many purchase_logs' do
    expect(described_class.reflect_on_association(:purchase_logs).macro).to eq(:has_many)
  end

  describe '.editable_statuses' do
    it 'includes draft and submitted' do
      expect(Purchase.editable_statuses).to include('draft', 'submitted')
    end

    it 'does not include ordered' do
      expect(Purchase.editable_statuses).not_to include('ordered')
    end
  end

  describe '.withdrawable_statuses' do
    it 'includes draft through approved' do
      expect(Purchase.withdrawable_statuses).to include('draft', 'approved')
    end

    it 'does not include ordered or declined' do
      expect(Purchase.withdrawable_statuses).not_to include('ordered', 'declined')
    end
  end

  describe '.ransackable_attributes' do
    it 'returns searchable attributes' do
      expect(Purchase.ransackable_attributes).to include('brief_description', 'purpose')
    end
  end

  describe '.ransackable_associations' do
    it 'returns searchable associations' do
      expect(Purchase.ransackable_associations).to include('cca', 'supplier')
    end
  end
end
