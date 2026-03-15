# == Schema Information
#
# Table name: users
#
#  id           :bigint           not null, primary key
#  discarded_at :datetime
#  email        :string
#  first_name   :string
#  surname      :string
#  user_type    :string
#  username     :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
FactoryBot.define do
  factory :user do
    sequence(:username) { |n| "user#{n}" }
    sequence(:email) { |n| "user#{n}@sheffield.ac.uk" }
    first_name { 'Test' }
    surname { 'User' }

    trait :student do
      user_type { 'student' }
    end

    trait :academic_lead do
      user_type { 'academic' }
    end

    trait :academic_coordinator do
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: 'academic_coordinator')
      end
    end

    trait :global_manager do
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: 'global_manager')
      end
    end

    trait :safety_coordinator do
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: 'safety_coordinator')
      end
    end

    trait :finance_coordinator do
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: 'finance_coordinator')
      end
    end

    trait :cca_technician do
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: 'cca_technician')
      end
    end

    trait :system_admin do
      after(:create) do |user|
        StaffAccess.create!(user_id: user.id, role: 'system_admin')
      end
    end
  end
end
