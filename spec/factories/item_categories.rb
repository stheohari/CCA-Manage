# frozen_string_literal: true

# == Schema Information
#
# Table name: item_categories
#
#  category     :string           not null, primary key
#  discarded_at :datetime
#  kind         :string           default("predefined"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  item_id      :bigint           not null, primary key
#
# Indexes
#
#  index_item_categories_on_category  (category)
#  index_item_categories_on_item_id   (item_id)
#  index_item_categories_on_kind      (kind)
#
# Foreign Keys
#
#  fk_rails_...  (item_id => items.id)
#
FactoryBot.define do
  factory :item_category do
    item
    category { Category::ELECTRICAL }
    kind { 'predefined' }

    # log_creator_id is a virtual attribute (attr_accessor) required by
    # the ItemCategoryLogChanges concern. Its before_create callback
    # writes an ItemLog audit row, and ItemLog validates presence of
    # creator_id — so without this the factory raises
    # "Validation failed: Creator must exist".
    transient do
      creator { association(:user) }
    end

    after(:build) do |ic, evaluator|
      ic.log_creator_id = evaluator.creator.id
      ic.is_original_purchase = evaluator.is_original_purchase
    end

    trait :mechanical do
      category { Category::MECHANICAL }
    end

    trait :chemical do
      category { Category::CHEMICAL }
    end

    trait :wiring do
      category { Category::WIRING }
    end

    trait :material do
      category { Category::MATERIAL }
    end

    trait :system do
      category { Category::SYSTEM }
    end

    trait :circuits do
      category { Category::CIRCUITS }
    end

    trait :software do
      category { Category::SOFTWARE }
    end

    trait :custom do
      kind { 'custom' }
      sequence(:category) { |n| "Custom Category #{n}" }
    end
  end
end
