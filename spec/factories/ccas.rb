# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string
#  discarded_at        :datetime
#  risk_assessment_url :string
#  title               :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
FactoryBot.define do
  factory :cca do
    sequence(:title) { |n| "CCA #{n}" }
    description { 'A co-curricular activity' }
  end
end
