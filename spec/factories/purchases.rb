# frozen_string_literal: true

# == Schema Information
#
# Table name: purchases
#
#  id                        :bigint           not null, primary key
#  brief_description         :string           not null
#  escalated_at              :datetime
#  escalation_reason         :string
#  priority_weighting        :integer          default(1), not null
#  purpose                   :string           not null
#  risk_assessment_url       :string
#  technical_file_url        :string
#  untrusted_supplier_reason :string
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  approval_step_id          :bigint
#  budget_id                 :bigint           not null
#  cca_id                    :bigint           not null
#  escalated_by_id           :bigint
#  previous_requestor_id     :bigint
#  requestor_id              :bigint           not null
#  supplier_id               :bigint           not null
#  withdrawn_by_id           :bigint
#
# Indexes
#
#  index_purchases_on_approval_step_id        (approval_step_id)
#  index_purchases_on_brief_description_trgm  (brief_description) USING gin
#  index_purchases_on_budget_id               (budget_id)
#  index_purchases_on_cca_id                  (cca_id)
#  index_purchases_on_escalated_by_id         (escalated_by_id)
#  index_purchases_on_previous_requestor_id   (previous_requestor_id)
#  index_purchases_on_priority_weighting      (priority_weighting)
#  index_purchases_on_requestor_id            (requestor_id)
#  index_purchases_on_supplier_id             (supplier_id)
#  index_purchases_on_withdrawn_by_id         (withdrawn_by_id)
#
# Foreign Keys
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (escalated_by_id => users.id)
#  fk_rails_...  (previous_requestor_id => users.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#  fk_rails_...  (withdrawn_by_id => users.id)
#
FactoryBot.define do
  factory :purchase do
    sequence(:brief_description) { |n| "Test purchase #{n}" }
    purpose { 'Testing purchase request' }
    risk_assessment_url { 'https://drive.google.com/file/d/test-ra' }

    cca
    requestor { association(:user) }
    budget    { association(:budget, cca: cca) }
    supplier

    # A purchase at the MEE safety review stage, with a pending first step.
    # Use this when a spec needs a purchase that has been submitted.
    trait :submitted do
      after(:create) do |purchase|
        purchase.submit!(user: purchase.requestor)
      end
    end

    # A purchase that has progressed to finance review (safety approved it).
    trait :at_finance_review do
      after(:create) do |purchase|
        purchase.submit!(user: purchase.requestor)
        reviewer = create(:user, :safety_team)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: reviewer,
          action: ReviewerAction::APPROVE,
          comment: 'Safety approved'
        )
      end
    end

    # A purchase that has reached order_approved (ready for technician to order).
    trait :order_approved do
      after(:create) do |purchase|
        purchase.submit!(user: purchase.requestor)
        safety = create(:user, :safety_team)
        finance = create(:user, :finance_team)
        purchase.transition_to!(
          next_stage: Stage::MEE_FINANCE_REVIEW,
          reviewer: safety,
          action: ReviewerAction::APPROVE
        )
        purchase.transition_to!(
          next_stage: Stage::ORDER_APPROVED,
          reviewer: finance,
          action: ReviewerAction::APPROVE
        )
      end
    end
  end
end
