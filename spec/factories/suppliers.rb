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
FactoryBot.define do
  factory :supplier do
    sequence(:supplier_name) { |n| "Supplier #{n}" }
    sequence(:supplier_code) { |n| "SUP#{n}" }
    trusted { true }
  end
end
