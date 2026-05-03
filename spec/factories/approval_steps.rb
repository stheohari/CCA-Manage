# frozen_string_literal: true

# == Schema Information
#
# Table name: approval_steps
#
#  id              :bigint           not null, primary key
#  comment         :string
#  reviewer_action :string
#  stage           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  purchase_id     :bigint           not null
#  reviewer_id     :bigint
#
# Indexes
#
#  index_approval_steps_on_purchase_id      (purchase_id)
#  index_approval_steps_on_reviewer_action  (reviewer_action)
#  index_approval_steps_on_reviewer_id      (reviewer_id)
#  index_approval_steps_on_stage            (stage)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#  fk_rails_...  (reviewer_id => users.id)
#
FactoryBot.define do
  factory :approval_step do
    purchase
    stage { Stage::REQUESTED }
    reviewer_action { nil }

    trait :requested          do stage { Stage::REQUESTED } end
    trait :mee_safety_review  do stage { Stage::MEE_SAFETY_REVIEW } end
    trait :mee_finance_review do stage { Stage::MEE_FINANCE_REVIEW } end
    trait :order_approved     do stage { Stage::ORDER_APPROVED } end
    trait :order_placed       do stage { Stage::ORDER_PLACED } end

    trait :approved do
      reviewer { association(:user) }
      reviewer_action { ReviewerAction::APPROVE }
    end

    trait :declined do
      reviewer { association(:user) }
      reviewer_action { ReviewerAction::DECLINE }
      comment { 'declined for testing' }
    end

    trait :withdrawn do
      reviewer { association(:user) }
      reviewer_action { ReviewerAction::WITHDRAW }
    end

    trait :request_more_info do
      reviewer { association(:user) }
      reviewer_action { ReviewerAction::REQUEST_MORE_INFO }
      comment { 'Please provide more details' }
    end
  end
end
