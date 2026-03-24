# frozen_string_literal: true

FactoryBot.define do
  factory :membership do
    association :user
    association :cca

    trait :finance_officer do
      role_name_id { 'finance_officer' }
    end

    trait :safety_officer do
      role_name_id { 'safety_officer' }
    end

    trait :project_lead do
      role_name_id { 'project_lead' }
    end

    trait :revoked do
      revoked_at { 1.day.ago }
    end
  end
end
