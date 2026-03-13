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
    uid { username }
    mail { email }

    trait :student do
      user_type { 'student' }
    end
  end
end
