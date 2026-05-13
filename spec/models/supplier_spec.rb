# frozen_string_literal: true

# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  comment       :string
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string           not null
#  trusted       :boolean          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_lower_supplier_code_prefix  (lower((supplier_code)::text) text_pattern_ops)
#  index_suppliers_on_lower_supplier_name_prefix  (lower((supplier_name)::text) text_pattern_ops)
#  index_suppliers_on_supplier_code               (supplier_code) UNIQUE
#  index_suppliers_on_supplier_name_trgm          (supplier_name) USING gin
#  index_suppliers_on_trusted                     (trusted)
#
require 'rails_helper'

RSpec.describe Supplier do
  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build(:supplier)).to be_valid
    end

    it 'requires supplier_name' do
      s = build(:supplier, supplier_name: nil)
      expect(s).not_to be_valid
      expect(s.errors[:supplier_name]).to include("can't be blank")
    end

    it 'requires supplier_code' do
      s = build(:supplier, supplier_code: nil)
      expect(s).not_to be_valid
      expect(s.errors[:supplier_code]).to include("can't be blank")
    end

    it 'requires supplier_code to be unique' do
      create(:supplier, supplier_code: 'DUP-1')
      s = build(:supplier, supplier_code: 'DUP-1')
      expect(s).not_to be_valid
      expect(s.errors[:supplier_code]).to include('has already been taken')
    end

    it 'requires trusted to be true or false (not nil)' do
      s = build(:supplier, trusted: nil)
      expect(s).not_to be_valid
      expect(s.errors[:trusted]).to include('is not included in the list')
    end

    it 'accepts trusted: false' do
      expect(build(:supplier, trusted: false)).to be_valid
    end
  end

  describe 'associations' do
    it 'has many purchases' do
      expect(described_class.reflect_on_association(:purchases).macro).to eq(:has_many)
    end

    it 'has many supplier_logs' do
      expect(described_class.reflect_on_association(:supplier_logs).macro).to eq(:has_many)
    end
  end

  describe 'scopes' do
    let!(:active)    { create(:supplier) }
    let!(:discarded) { create(:supplier).tap(&:destroy) }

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
      s = create(:supplier)
      s.destroy
      expect(s.reload.discarded_at).to be_present
    end

    it '#destroy! sets discarded_at' do
      s = create(:supplier)
      s.destroy!
      expect(s.reload.discarded_at).to be_present
    end
  end

  describe '.search_name' do
    let!(:arrow) { create(:supplier, supplier_name: 'Arrow Electronics', supplier_code: 'ARR-01') }
    let!(:abbey) { create(:supplier, supplier_name: 'Abbey Parts',       supplier_code: 'ABB-01') }
    let!(:rs)    { create(:supplier, supplier_name: 'RS Components',     supplier_code: 'RS-01') }

    it 'prefix-matches supplier_name' do
      result = described_class.search_name('Arr', 10).map(&:id)
      expect(result).to include(arrow.id)
      expect(result).not_to include(rs.id)
    end

    it 'prefix-matches supplier_code' do
      result = described_class.search_name('ABB', 10).map(&:id)
      expect(result).to include(abbey.id)
    end

    it 'is case-insensitive' do
      result = described_class.search_name('arr', 10).map(&:id)
      expect(result).to include(arrow.id)
    end

    it 'returns [] for blank input' do
      expect(described_class.search_name('', 10)).to eq([])
      expect(described_class.search_name('   ', 10)).to eq([])
    end

    it 'excludes discarded suppliers' do
      arrow.destroy
      result = described_class.search_name('Arr', 10).map(&:id)
      expect(result).not_to include(arrow.id)
    end

    it 'limits results to the rows parameter' do
      expect(described_class.search_name('A', 1).size).to eq(1)
    end
  end

  describe '#last_used' do
    let(:supplier) { create(:supplier) }
    let(:cca) { create(:cca) }
    let(:budget) do
      Budget.create_budget('500500', BudgetType::COST_CENTRE, cca.id, 1000, create(:user).id, nil)
    end
    let(:requestor) { create(:user, user_type: UserType::ACADEMIC) }

    it 'returns the most recently updated purchase, not the oldest' do
      older = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier, budget: budget,
                               brief_description: 'Old', purpose: 'old purpose')
      older.update_columns(updated_at: 30.days.ago)

      newer = Purchase.create!(requestor: requestor, cca: cca, supplier: supplier, budget: budget,
                               brief_description: 'New', purpose: 'new purpose')
      newer.update_columns(updated_at: 1.day.ago)

      expect(supplier.last_used).to eq(newer)
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists name, code and trusted' do
      expect(described_class.ransackable_attributes).to match_array(%w[supplier_code supplier_name trusted supplier_created_at_date])
    end
  end
end
