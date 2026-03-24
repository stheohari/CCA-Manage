# frozen_string_literal: true

# Role-checking and permission helper methods for the User model.
# Added by T-05 (Permissions System). These methods are consumed by Ability.
module T05Permissions
  extend ActiveSupport::Concern

  FINANCE_TRAINING_TITLE = 'Finance'

  # A student is any academic user who is not an academic lead
  def student?
    user_type == UserType::ACADEMIC && !academic_lead?
  end

  # An academic lead has an active academic_access with the academic_lead role
  def academic_lead?
    user_type == UserType::ACADEMIC &&
      academic_accesses
        .joins(:team_role)
        .where(revoked_at: nil, team_roles: { role_type: RoleTypeAcademic::ACADEMIC_LEAD })
        .exists?
  end

  def academic_coordinator?
    active_staff_role?(RoleMee::READ_ONLY_REVIEWER)
  end

  def global_manager?
    active_staff_role?(RoleMee::READ_ONLY_REVIEWER)
  end

  # Staff role predicates (from staff_accesses table)
  # Staff can hold multiple roles. Roles can be soft-revoked via revoked_at.

  def safety_coordinator?
    active_staff_role?(RoleMee::SAFETY_COORDINATOR)
  end

  def finance_coordinator?
    active_staff_role?(RoleMee::FINANCE_COORDINATOR)
  end

  def cca_technician?
    active_staff_role?(RoleMee::ADMIN_TEAM)
  end

  def system_admin?
    active_staff_role?(RoleMee::ADMIN_TEAM)
  end

  # CCA membership helpers (from academic_accesses table)

  # Returns all active CCA IDs for this user.
  def cca_ids
    AcademicAccess
      .where(user_id: id, revoked_at: nil)
      .pluck(:cca_id)
  end

  # Returns the user's functional role within a specific CCA.
  def cca_role(cca_id = nil)
    scope = AcademicAccess
            .joins(:team_role)
            .where(user_id: id, revoked_at: nil)
    scope = scope.where(cca_id: cca_id) if cca_id
    scope.pick('team_roles.role_type')
  end

  # Returns CCA IDs where this user is assigned as academic lead.
  def led_cca_ids
    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil, team_roles: { role_type: RoleTypeAcademic::ACADEMIC_LEAD })
      .pluck(:cca_id)
  end

  # Returns all CCA roles for this user (for checking elevated roles across CCAs).
  def cca_roles
    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil)
      .pluck('team_roles.role_type')
  end

  # Checks whether the user has completed finance training (REQ-09, REQ-26).
  def finance_trained?
    AssignedTraining
      .joins('INNER JOIN training_modules ON training_modules.id = assigned_trainings.training_id')
      .where(user_id: id, discarded_at: nil)
      .where.not(completed_at: nil)
      .where(training_modules: { title: FINANCE_TRAINING_TITLE })
      .exists?
  end

  private

  def active_staff_role?(role_name)
    StaffAccess
      .where(user_id: id, role: role_name, revoked_at: nil)
      .exists?
  end
end
