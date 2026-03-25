# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    sequence(:username) { |n| "user#{n}" }
    sequence(:email) { |n| "user#{n}@sheffield.ac.uk" }
    first_name { 'Test' }
    surname { 'User' }
    user_type { UserType::ACADEMIC }

    trait :student do
      user_type { UserType::ACADEMIC }
    end

    trait :academic_lead do
      user_type { UserType::ACADEMIC }
    end

    trait :academic_coordinator do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::READ_ONLY_REVIEWER,
                            assigned_by_id: user.id)
      end
    end

    trait :global_manager do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::READ_ONLY_REVIEWER,
                            assigned_by_id: user.id)
      end
    end

    trait :safety_coordinator do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::SAFETY_COORDINATOR,
                            assigned_by_id: user.id)
      end
    end

    trait :finance_coordinator do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::FINANCE_COORDINATOR,
                            assigned_by_id: user.id)
      end
    end

    trait :cca_technician do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::ADMIN_TEAM, assigned_by_id: user.id)
      end
    end

    trait :system_admin do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::ADMIN_TEAM, assigned_by_id: user.id)
      end
    end
  end
end
