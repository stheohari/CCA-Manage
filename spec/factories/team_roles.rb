# == Schema Information
#
# Table name: team_roles
#
#  role_name  :string           not null, primary key
#  role_type  :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
FactoryBot.define do
  factory :team_role do
    role_name { 'member' }
    role_type { 'student' }
  end
end
