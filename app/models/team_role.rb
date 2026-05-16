# frozen_string_literal: true
# Defines a role that can be assigned to CCA members via AcademicAccess.
# role_type is the system enum (student, project_lead, finance_officer, etc.)
# role_name is the human-readable display name (can be customised by admin staff).
# Uses soft-delete (discarded_at).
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
class TeamRole < ApplicationRecord

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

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
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Academic role was created",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "CREATE",
      importance: "MEDIUM",
      associated: {primary: {role: role_name}, role_type: RoleTypeAcademic.humanise(role_type)},
      effects: {role: id},
      data: {},
      )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Academic role was deleted",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "MEDIUM",
      associated: {primary: {role: role_name}},
      effects: {role: id},
      data: {},
      )
  end

  def log_updated
    if saved_change_to_role_type?
      old_type, new_type = saved_change_to_role_type
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Academic role's type was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "MEDIUM",
        associated: {primary: {role: role_name}},
        effects: {role: id},
        data: {role_type: {from: RoleTypeAcademic.humanise(old_type), to: RoleTypeAcademic.humanise(new_type)}},
        )
    end
    if saved_change_to_role_name?
      old_name, new_name = saved_change_to_role_name
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Academic role's name was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {role: role_name}},
        effects: {role: id},
        data: {role_name: {from: old_name, to: new_name}},
        )
    end
  end
end
