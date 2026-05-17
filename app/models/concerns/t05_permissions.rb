# frozen_string_literal: true

# Role-checking methods for the User model.
# Provides boolean methods (student?, academic_lead?, safety_coordinator?, etc.)
# and query helpers (cca_ids, cca_roles, finance_trained?) used by the
# Ability class for CanCanCan authorisation.
#
# Academic roles are determined by AcademicAccess records and team_role types.
# Staff roles are determined by active StaffAccess records.
# Finance training status is checked via completed AssignedTraining records.

module T05Permissions
  extend ActiveSupport::Concern

  FINANCE_TRAINING_TITLE = 'Finance'

  def student?
    user_type == UserType::ACADEMIC && !academic_lead?
  end

  def academic_lead?
    user_type == UserType::ACADEMIC &&
      academic_accesses
        .joins(:team_role)
        .exists?(revoked_at: nil, team_roles: { role_type: RoleTypeAcademic::ACADEMIC_LEAD })
  end

  def academic_coordinator?
    active_staff_role?(RoleMee::READ_ONLY_REVIEWER)
  end

  def global_manager?
    active_staff_role?(RoleMee::READ_ONLY_REVIEWER)
  end

  def safety_coordinator?
    active_staff_role?(RoleMee::SAFETY_COORDINATOR)
  end

  def safety_team?
    active_staff_role?(RoleMee::SAFETY_TEAM)
  end

  def finance_coordinator?
    active_staff_role?(RoleMee::FINANCE_COORDINATOR)
  end

  def finance_team?
    active_staff_role?(RoleMee::FINANCE_TEAM)
  end

  def cca_technician?
    active_staff_role?(RoleMee::CCA_TECHNICIAN)
  end

  def system_admin?
    active_staff_role?(RoleMee::ADMIN_TEAM)
  end

  def cca_ids
    AcademicAccess
      .where(user_id: id, revoked_at: nil)
      .pluck(:cca_id)
  end

  def cca_role(cca_id)
    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil, cca_id: cca_id)
      .pick('team_roles.role_type')
  end

  def led_cca_ids
    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil, team_roles: { role_type: RoleTypeAcademic::ACADEMIC_LEAD })
      .pluck(:cca_id)
  end

  # CCAs where the user is specifically the Project Lead. Used by
  # REQ-15A so only the Project Lead can change a request's priority
  # weighting within their CCA. No finance-training gate here:
  # prioritising is about review ordering, not submitting.
  def project_lead_cca_ids
    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil, team_roles: { role_type: RoleTypeAcademic::PROJECT_LEAD })
      .pluck(:cca_id)
  end

  def cca_roles
    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil)
      .pluck('team_roles.role_type')
  end

  ELEVATED_TEAM_ROLES = [
    RoleTypeAcademic::FINANCE_OFFICER,
    RoleTypeAcademic::SAFETY_OFFICER,
    RoleTypeAcademic::PROJECT_LEAD
  ].freeze

  def elevated_cca_ids
    return [] unless finance_trained?

    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil,
             team_roles: { role_type: ELEVATED_TEAM_ROLES })
      .pluck(:cca_id)
      .uniq
  end

  def finance_trained?
    AssignedTraining
      .joins('INNER JOIN training_modules ON training_modules.id = assigned_trainings.training_id')
      .where(user_id: id, discarded_at: nil)
      .where.not(completed_at: nil)
      .exists?(training_modules: { title: FINANCE_TRAINING_TITLE })
  end

  private

  def active_staff_role?(role_name)
    StaffAccess
      .exists?(user_id: id, role: role_name, revoked_at: nil)
  end
end
