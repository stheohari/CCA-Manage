# frozen_string_literal: true

# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string           not null
#  trusted       :boolean          default(FALSE), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_supplier_code  (supplier_code) UNIQUE
#  index_suppliers_on_trusted        (trusted)
#
require 'rails_helper'

RSpec.describe Supplier do
  it 'creates a supplier' do
    supplier = create(:supplier)
    expect(supplier).to be_persisted
  end

  it 'has many purchases' do
    expect(described_class.reflect_on_association(:purchases).macro).to eq(:has_many)
  end

  it 'soft deletes with discarded_at' do
    supplier = create(:supplier)
    supplier.destroy
    expect(supplier.reload.discarded_at).to be_present
  end
end
