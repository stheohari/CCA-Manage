# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                 :bigint           not null, primary key
#  current_sign_in_at :datetime
#  current_sign_in_ip :string
#  discarded_at       :datetime
#  email              :string           not null
#  first_name         :string           not null
#  last_sign_in_at    :datetime
#  last_sign_in_ip    :string
#  mail               :string
#  sign_in_count      :integer          default(0), not null
#  surname            :string           not null
#  uid                :string
#  user_type          :string           not null
#  username           :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
# Indexes
#
#  index_users_on_email     (email)
#  index_users_on_username  (username) UNIQUE
#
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

    trait :safety_team do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::SAFETY_TEAM,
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

    trait :finance_team do
      user_type { UserType::STAFF }
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: RoleMee::FINANCE_TEAM,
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
        StaffAccess.create!(user_id: user.id, role: RoleMee::CCA_TECHNICIAN, assigned_by_id: user.id)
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
