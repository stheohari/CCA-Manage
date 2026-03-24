# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string           not null
#  trusted       :boolean          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_supplier_code  (supplier_code) UNIQUE
#  index_suppliers_on_trusted        (trusted)
#
require 'rails_helper'

RSpec.describe Supplier, type: :model do
  it 'creates a supplier' do
    supplier = create(:supplier)
    expect(supplier).to be_persisted
  end

  it 'has many purchases' do
    expect(described_class.reflect_on_association(:purchases).macro).to eq(:has_many)
  end

  it 'has many supplier_logs' do
    expect(described_class.reflect_on_association(:supplier_logs).macro).to eq(:has_many)
  end

  it 'soft deletes with discarded_at' do
    supplier = create(:supplier)
    supplier.destroy
    expect(supplier.reload.discarded_at).to be_present
  end

  it 'destroy! also soft deletes' do
    supplier = create(:supplier)
    supplier.destroy!
    expect(supplier.reload.discarded_at).to be_present
  end

  describe 'scopes' do
    it '.active returns non-discarded suppliers' do
      active = create(:supplier)
      discarded = create(:supplier)
      discarded.destroy
      expect(Supplier.active).to include(active)
      expect(Supplier.active).not_to include(discarded)
    end

    it '.discarded returns discarded suppliers' do
      supplier = create(:supplier)
      supplier.destroy
      expect(Supplier.discarded).to include(supplier)
    end
  end

  describe '.search_name' do
    it 'returns suppliers matching the name prefix' do
      create(:supplier, supplier_name: 'Alpha Corp', supplier_code: 'A001', trusted: true)
      create(:supplier, supplier_name: 'Beta Inc', supplier_code: 'B001', trusted: false)
      results = Supplier.search_name('Alpha')
      expect(results.length).to eq(1)
      expect(results.first.supplier_name).to eq('Alpha Corp')
    end

    it 'returns empty when no match' do
      create(:supplier, supplier_name: 'Alpha Corp', supplier_code: 'A001', trusted: true)
      results = Supplier.search_name('Zzz')
      expect(results.length).to eq(0)
    end

    it 'is case insensitive' do
      create(:supplier, supplier_name: 'Alpha Corp', supplier_code: 'A001', trusted: true)
      results = Supplier.search_name('alpha')
      expect(results.length).to eq(1)
    end
  end

  describe '.ransackable_attributes' do
    it 'returns searchable attributes' do
      expect(Supplier.ransackable_attributes).to include('supplier_name', 'trusted')
    end
  end
end
