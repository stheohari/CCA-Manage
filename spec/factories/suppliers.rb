# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  deleted_at    :datetime
#  supplier_code :string
#  supplier_name :string
#  trusted       :boolean
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_deleted_at  (deleted_at)
#  index_suppliers_on_trusted     (trusted)
#
FactoryBot.define do
  factory :supplier do
    sequence(:supplier_name) { |n| "Supplier #{n}" }
    sequence(:supplier_code) { |n| "SUP#{n}" }
    trusted { true }
  end
end
