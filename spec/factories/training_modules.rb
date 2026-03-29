# frozen_string_literal: true

# == Schema Information
#
# Table name: training_modules
#
#  id           :bigint           not null, primary key
#  description  :string           not null
#  discarded_at :datetime
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
FactoryBot.define do
  factory :training_module do
    sequence(:title) { |n| "Training Module #{n}" }
    description { 'A training module description' }

    trait :finance do
      title { 'Finance' }
    end

    trait :safety do
      title { 'Safety' }
    end

    trait :discarded do
      discarded_at { Time.current }
    end
  end
end
