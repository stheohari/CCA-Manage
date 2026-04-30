# frozen_string_literal: true

# == Schema Information
#
# Table name: training_modules
#
#  id            :bigint           not null, primary key
#  description   :string           not null
#  discarded_at  :datetime
#  title         :string           not null
#  training_type :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_training_modules_on_training_type  (training_type)
#
FactoryBot.define do
  factory :training_module do
    sequence(:title) { |n| "Training Module #{n}" }
    description { 'A training module description' }
    training_type { TrainingType::CUSTOM }

    trait :finance do
      title { 'Finance' }
      training_type { TrainingType::FINANCE }
    end

    trait :safety do
      title { 'Safety' }
      training_type { TrainingType::SAFETY }
    end

    trait :discarded do
      discarded_at { Time.current }
    end
  end
end
