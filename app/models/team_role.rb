# == Schema Information
#
# Table name: team_roles
#
#  role_name  :string           not null, primary key
#  role_type  :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class TeamRole < ApplicationRecord
  self.primary_key = :role_name

  has_many :memberships, foreign_key: :role_name_id, primary_key: :role_name,
           inverse_of: :team_role, dependent: :restrict_with_error
  has_many :academic_accesses, foreign_key: :role_name_id, primary_key: :role_name,
           inverse_of: :team_role, dependent: :restrict_with_error
end
