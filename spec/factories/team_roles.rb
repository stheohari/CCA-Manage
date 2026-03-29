# frozen_string_literal: true

# == Schema Information
#
# Table name: team_roles
#
#  id           :bigint           not null, primary key
#  discarded_at :datetime
#  role_name    :string           not null
#  role_type    :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
FactoryBot.define do
  factory :team_role do
    role_name { 'member' }
    role_type { 'student' }
  end
end
