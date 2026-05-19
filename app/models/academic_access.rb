# frozen_string_literal: true
# Links a user to a CCA with a specific team role.
# This is the primary membership table
# Uses soft-revocation (revoked_at) rather than deletion.
# Records who assigned the access (assigned_by_id) for auditing.
# == Schema Information
#
# Table name: academic_accesses
#
#  id             :bigint           not null, primary key
#  archived_at    :datetime
#  revoked_at     :datetime
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint           not null
#  cca_id         :bigint           not null
#  team_role_id   :bigint           not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_academic_accesses_on_archived_at     (archived_at)
#  index_academic_accesses_on_assigned_by_id  (assigned_by_id)
#  index_academic_accesses_on_cca_id          (cca_id)
#  index_academic_accesses_on_revoked_at      (revoked_at)
#  index_academic_accesses_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (team_role_id => team_roles.id) ON DELETE => nullify
#  fk_rails_...  (user_id => users.id)
#
class AcademicAccess < ApplicationRecord
  include TrackableHistory

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

  belongs_to :user
  belongs_to :cca
  belongs_to :team_role
  belongs_to :assigned_by, class_name: 'User', optional: true

  scope :active,    -> { where(revoked_at: nil) }
  scope :discarded, -> { where.not(revoked_at: nil) }

  def destroy
    run_callbacks(:destroy) do
      update_columns(revoked_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(revoked_at: Time.current)
    end
  end
  def self.ransackable_attributes(auth_object = nil)
    %w[assigned_by_id cca_id created_at id revoked_at team_role_id updated_at user_id]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[assigned_by team_role cca]
  end

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "User assigned to CCA",
      actor_name: self.assigned_by.username || "System",
      actor_type: self.assigned_by.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: self.assigned_by.id,
      action: "CREATE",
      importance: "INFO",
      associated: {primary: {user: self.user.username}, cca: self.cca.title, role: RoleTypeAcademic.humanise(self.team_role.role_type)},
      effects: {user: self.user.id, cca: self.cca.id, role: self.team_role.id},
      data: {},
      )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "User was removed from CCA",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "MEDIUM",
      associated: {primary: {user: self.user.username}, cca: self.cca.title},
      effects: {user: self.user.id, cca: self.cca.id, role: self.team_role.id},
      data: {},
      )
  end

  def log_updated
    if saved_change_to_team_role_id?
      old_role_id, new_role_id = saved_change_to_team_role_id
      roles = TeamRole.where(id: [old_role_id, new_role_id]).index_by(&:id)
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Role was updated",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {user: self.user.username}, cca: self.cca.title},
        effects: {user: self.user.id, cca: self.cca.id, role: [new_role_id, old_role_id]},
        data: {team_role: {from: roles[old_role_id].role_name, to: roles[new_role_id].role_name}},
        )
    end
    if saved_change_to_cca_id?
      old_cca_id, new_cca_id = saved_change_to_cca_id
      ccas = Cca.where(id: [old_cca_id, new_cca_id]).index_by(&:id)
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "User changed CCA",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {user: self.user.username}, cca: self.cca.title},
        effects: {user: self.user.id, cca: [old_cca_id, new_cca_id]},
        data: {user_cca: {from: ccas[old_cca_id].title, to: ccas[new_cca_id].title}},
        )
    end
  end

end
