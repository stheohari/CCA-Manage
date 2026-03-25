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
    title { 'Safety' }
    description { 'Training module' }

    trait :finance do
      title { 'Finance' }
      description { 'Mandatory finance training' }
    end
  end
end
