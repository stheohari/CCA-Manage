# frozen_string_literal: true

# Role-checking and permission helper methods for the User model.
# Added by T-05 (Permissions System). These methods are consumed by Ability.
module T05Permissions
  extend ActiveSupport::Concern

  FINANCE_TRAINING_TITLE = 'Finance'

  # Primary type predicates (from users.user_type column)

  def student?
    user_type == 'student'
  end

  def academic_lead?
    academic_accesses.where(revoked_at: nil, role_name_id: 'academic_lead').exists?
  end

  def academic_coordinator?
    staff_accesses.where(revoked_at: nil, role: 'academic_coordinator').exists?
  end

  def global_manager?
    active_staff_role?('global_manager')
  end

  # Staff role predicates (from staff_accesses table)
  # Staff can hold multiple roles. Roles can be soft-revoked via revoked_at.

  def safety_coordinator?
    active_staff_role?('safety_coordinator')
  end

  def finance_coordinator?
    active_staff_role?('finance_coordinator')
  end

  def cca_technician?
    active_staff_role?('cca_technician')
  end

  def system_admin?
    active_staff_role?('system_admin')
  end

  # CCA membership helpers (from academic_accesses table)

  # Returns the CCA ID for this user's single active CCA membership.
  # Students belong to exactly one CCA (REQ-04).
  def cca_id
    AcademicAccess
      .where(user_id: id, revoked_at: nil)
      .pick(:cca_id)
  end

  # Returns the user's functional role within their CCA (e.g. "finance_officer").
  def cca_role
    AcademicAccess
      .where(user_id: id, revoked_at: nil)
      .pick(:role_name_id)
  end

  # Returns CCA IDs where this user is assigned as academic lead.
  def led_cca_ids
    AcademicAccess
      .where(user_id: id, role_name_id: 'academic_lead', revoked_at: nil)
      .pluck(:cca_id)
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
