# frozen_string_literal: true

# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string           not null
#  discarded_at        :datetime
#  risk_assessment_url :string           not null
#  title               :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
FactoryBot.define do
  factory :cca do
    sequence(:title) { |n| "CCA #{n}" }
    description { 'A co-curricular activity' }
    risk_assessment_url { 'http://example.com/risk.pdf' }
  end
end
