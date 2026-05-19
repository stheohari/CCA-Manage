# frozen_string_literal: true
# frozen_string_literal: true

# Links a user to an MEE staff role. A user can have multiple staff roles.
# Roles are defined in the RoleMee enum (safety_team, finance_team, admin_team, etc.).
# Uses soft-revocation (revoked_at) rather than deletion to maintain history.
# Records who assigned the role (assigned_by_id) for auditing.
# == Schema Information
#
# Table name: staff_accesses
#
#  id             :bigint           not null, primary key
#  archived_at    :datetime
#  revoked_at     :datetime
#  role           :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint           not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_staff_accesses_on_archived_at     (archived_at)
#  index_staff_accesses_on_assigned_by_id  (assigned_by_id)
#  index_staff_accesses_on_revoked_at      (revoked_at)
#  index_staff_accesses_on_role            (role)
#  index_staff_accesses_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (user_id => users.id)
#
class StaffAccess < ApplicationRecord
  include TrackableHistory

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

  belongs_to :user
  belongs_to :assigned_by, class_name: 'User', optional: true

  validates :role, presence: true, inclusion: { in: RoleMee.values }

  scope :active, -> { where(revoked_at: nil) }
  scope :discarded, -> { where.not(revoked_at: nil) }

  def self.ransackable_attributes(_auth_object = nil)
    %w[role]
  end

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

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Staff member was assigned role",
      actor_name: self.assigned_by.username || "System",
      actor_type: self.assigned_by.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: self.assigned_by.id,
      action: "CREATE",
      importance: "MEDIUM",
      associated: {primary: {user: self.user.username, mee_role: RoleMee.humanise(self.role)}},
      effects: { user: self.user.id },
      data: {},
    )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Staff member's role was revoked",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "MEDIUM",
      associated: {primary: {user: self.user.username, mee_role: RoleMee.humanise(self.role)}},
      effects: { user: self.user.id },
      data: {},
    )
  end

  def log_updated
    return unless saved_change_to_role?
    old_role, new_role = saved_change_to_role
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Staff member's role was changed",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "UPDATE",
      importance: "MEDIUM",
      associated: {primary: {user: self.user.username, mee_role: RoleMee.humanise(self.role)}},
      effects: {user: self.user.id},
      data: { mee_role: { from: RoleMee.humanise(old_role), to: RoleMee.humanise(new_role) } },
    )
  end
end
