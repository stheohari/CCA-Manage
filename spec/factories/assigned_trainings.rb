# frozen_string_literal: true

FactoryBot.define do
  factory :assigned_training do
    association :user
    association :training_module
    completed_at { Time.current }
    association :marker, factory: :user
    association :creator, factory: :user

    trait :completed do
      completed_at { Time.current }
      association :marker, factory: :user
    end

    trait :pending do
      completed_at { Time.current }
      marker { nil }
    end

    trait :discarded do
      discarded_at { Time.current }
    end
  end
end
