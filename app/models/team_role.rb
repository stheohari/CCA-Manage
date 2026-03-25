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
# frozen_string_literal: true

class TeamRole < ApplicationRecord
  validates :role_name, presence: true
  validates :role_type, presence: true
end
