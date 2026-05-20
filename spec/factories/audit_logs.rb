# == Schema Information
#
# Table name: audit_logs
#
#  id          :bigint           not null, primary key
#  action      :string
#  actor_name  :string
#  actor_type  :string
#  associated  :jsonb
#  data        :jsonb
#  description :text
#  effects     :jsonb
#  importance  :string
#  occurred_at :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  actor_id    :bigint
#
FactoryBot.define do
  factory :audit_log do
    action { 'Created' }
    actor_name { 'Test User' }
    actor_type { 'User' }
    description { 'Created a new resource' }
    importance { 'low' }
    occurred_at { Time.current }
  end
end
