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

# Defines a role that can be assigned to CCA members via AcademicAccess.
# role_type is the system enum (student, project_lead, finance_officer, etc.)
# role_name is the human-readable display name (can be customised by admin staff).
# Uses soft-delete (discarded_at).

class TeamRole < ApplicationRecord
  validates :role_name, presence: true
  validates :role_type, presence: true

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
