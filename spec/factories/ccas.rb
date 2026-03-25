# frozen_string_literal: true

FactoryBot.define do
  factory :cca do
    sequence(:title) { |n| "CCA #{n}" }
    description { 'A co-curricular activity' }
    risk_assessment_url { 'http://example.com/risk.pdf' }
  end
end
