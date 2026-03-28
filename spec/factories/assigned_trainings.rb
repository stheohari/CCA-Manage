# frozen_string_literal: true

# == Schema Information
#
# Table name: assigned_trainings
#
#  completed_at :datetime
#  discarded_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :bigint           not null
#  marker_id    :bigint
#  training_id  :bigint           not null, primary key
#  user_id      :bigint           not null, primary key
#
# Indexes
#
#  index_assigned_trainings_on_creator_id   (creator_id)
#  index_assigned_trainings_on_marker_id    (marker_id)
#  index_assigned_trainings_on_training_id  (training_id)
#  index_assigned_trainings_on_user_id      (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (marker_id => users.id)
#  fk_rails_...  (training_id => training_modules.id)
#  fk_rails_...  (user_id => users.id)
#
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
      completed_at { nil }
      marker { nil }
    end

    trait :discarded do
      discarded_at { Time.current }
    end
  end
end
