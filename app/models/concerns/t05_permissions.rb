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

  # True if the user is an academic who is not an academic lead, i.e.
  # a regular student.
  #
  # @return [Boolean]
  def student?
    user_type == UserType::ACADEMIC && !academic_lead?
  end

  # True if the user holds an active Academic Lead team role on any CCA.
  #
  # @return [Boolean]
  def academic_lead?
    user_type == UserType::ACADEMIC &&
      academic_accesses
        .joins(:team_role)
        .exists?(revoked_at: nil, team_roles: { role_type: RoleTypeAcademic::ACADEMIC_LEAD })
  end

  # True if the user has the read only reviewer staff role.
  #
  # @return [Boolean]
  def academic_coordinator?
    active_staff_role?(RoleMee::READ_ONLY_REVIEWER)
  end

  # True if the user has the read only reviewer staff role.
  #
  # @note Currently backed by the same role as #academic_coordinator, so
  #   the two return the same result.
  #
  # @return [Boolean]
  def global_manager?
    active_staff_role?(RoleMee::READ_ONLY_REVIEWER)
  end

  # True if the user has an active Safety Coordinator staff role.
  #
  # @return [Boolean]
  def safety_coordinator?
    active_staff_role?(RoleMee::SAFETY_COORDINATOR)
  end

  # True if the user has an active Safety Team staff role.
  #
  # @return [Boolean]
  def safety_team?
    active_staff_role?(RoleMee::SAFETY_TEAM)
  end

  # True if the user has an active Finance Coordinator staff role.
  #
  # @return [Boolean]
  def finance_coordinator?
    active_staff_role?(RoleMee::FINANCE_COORDINATOR)
  end

  # True if the user has an active Finance Team staff role.
  #
  # @return [Boolean]
  def finance_team?
    active_staff_role?(RoleMee::FINANCE_TEAM)
  end

  # True if the user has an active CCA Technician staff role.
  #
  # @return [Boolean]
  def cca_technician?
    active_staff_role?(RoleMee::CCA_TECHNICIAN)
  end

  # True if the user has an active System Admin staff role.
  #
  # @return [Boolean]
  def system_admin?
    active_staff_role?(RoleMee::ADMIN_TEAM)
  end

  # The ids of every CCA the user is an active member of.
  #
  # @return [Array<Integer>] CCA ids
  def cca_ids
    AcademicAccess
      .where(user_id: id, revoked_at: nil)
      .pluck(:cca_id)
  end

  # The user's team role type within one specific CCA.
  #
  # @param cca_id [Integer] the CCA to check
  # @return [String, nil] the role type, or nil if not a member of that CCA
  def cca_role(cca_id)
    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil, cca_id: cca_id)
      .pick('team_roles.role_type')
  end

  # The ids of CCAs where the user is an active Academic Lead.
  #
  # @return [Array<Integer>] CCA ids the user leads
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

  # Every team role type the user holds across all their CCAs.
  #
  # @return [Array<String>] role type values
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

  # The ids of CCAs where the user holds an elevated team role (Finance
  # Officer, Safety Officer, or Project Lead). Returns an empty array if
  # the user is not finance trained, since elevated actions need it.
  #
  # @return [Array<Integer>] CCA ids where the user has an elevated role
  def elevated_cca_ids
    return [] unless finance_trained?

    AcademicAccess
      .joins(:team_role)
      .where(user_id: id, revoked_at: nil,
             team_roles: { role_type: ELEVATED_TEAM_ROLES })
      .pluck(:cca_id)
      .uniq
  end

  # True if the user has a completed Finance training assignment.
  # Gates who can submit and take over purchase requests.
  #
  # @return [Boolean]
  def finance_trained?
    AssignedTraining
      .joins('INNER JOIN training_modules ON training_modules.id = assigned_trainings.training_id')
      .where(user_id: id, discarded_at: nil)
      .where.not(completed_at: nil)
      .exists?(training_modules: { title: FINANCE_TRAINING_TITLE })
  end

  private

  # True if the user has an active StaffAccess row for the given role.
  # Backs all the staff role boolean methods above.
  #
  # @param role_name [String] a RoleMee value
  # @return [Boolean]
  def active_staff_role?(role_name)
    StaffAccess
      .exists?(user_id: id, role: role_name, revoked_at: nil)
  end
end
