# frozen_string_literal: true

# == Schema Information
#
# Table name: items
#
#  id              :bigint           not null, primary key
#  custom_category :string
#  description     :string           not null
#  discarded_at    :datetime
#  product_code    :string           not null
#  product_url     :string           not null
#  quantity        :decimal(, )      not null
#  unit_cost       :decimal(, )      not null
#  vat_included    :boolean          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  purchase_id     :bigint           not null
#
# Indexes
#
#  index_items_on_description_trgm   (description) USING gin
#  index_items_on_product_code_trgm  (product_code) USING gin
#  index_items_on_purchase_id        (purchase_id)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#
FactoryBot.define do
  factory :item do
    sequence(:description)  { |n| "Test item #{n}" }
    sequence(:product_code) { |n| "SKU-#{n}" }
    product_url  { 'https://example.com/product' }
    quantity     { 1 }
    unit_cost    { 9.99 }
    vat_included { true }
    is_original_purchase { true }

    purchase

    trait :vat_excluded do
      vat_included { false }
    end

    trait :discarded do
      discarded_at { Time.current }
    end
  end
end
