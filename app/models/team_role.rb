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
  has_many :academic_accesses

  validates :role_name, presence: true
  validates :role_type, presence: true, inclusion: { in: RoleTypeAcademic::VALUES }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  ransacker :role_created_at_date, type: :date do
    Arel.sql('team_roles.created_at::date')
  end

  ransacker :role_updated_at_date, type: :date do
    Arel.sql('team_roles.updated_at::date')
  end

  ransacker :usage_count, type: :integer do
    Arel.sql(<<-SQL.squish)
      (
        SELECT COUNT(*)
        FROM academic_accesses
        WHERE academic_accesses.team_role_id = team_roles.id
        AND academic_accesses.revoked_at IS NULL
      )
    SQL
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[role_name role_type updated_at role_updated_at_date created_at role_created_at_date usage_count]
  end

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
