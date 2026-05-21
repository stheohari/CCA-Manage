# frozen_string_literal: true

# Central authorisation rules for the entire app, used by CanCanCan.
# Every controller calls `authorize!` which consults this class to decide
# whether the current user can perform the requested action on a resource.
#
# Each role gets its own private method (student_permissions,
# safety_permissions, etc.) that adds CanCan `can` rules. Multiple
# methods may run for the same user (e.g. a safety_team user who is
# also a student in a CCA gets both sets of rules).
#
# Role reference (Section 3 of the Requirements Specification):
#
# - Student: member of one or more CCAs. Elevated team roles
#   (finance_officer, safety_officer, project_lead) unlock takeover.
#   Finance training is required to submit or edit purchases.
# - Academic Lead: oversees assigned CCAs, view-only..
# - Academic Coordinator: view-only across all CCAs.
# - Safety Team/Safety Coordinator: equal permissions at the safety
#   review stage, no tiered access.
# - Finance Team/Finance Coordinator: finance review stage actions,
#   budget management, supplier import.
# - CCA Technician: order placement and order rollback (unable_to_order),
#   training mark-complete.
# - System Administrator: user, CCA, role, and training admin.
# - Global Manager: read-only summary dashboards
#
# @see T05Permissions for the boolean role-check methods
#   (`user.safety_team?`, `user.system_admin?`, etc.) used to dispatch
#   the right permission method below.
class Ability
  include CanCan::Ability

  # Builds the full CanCanCan permission set for the given user based on
  # every role they hold. Called once per request by CanCanCan. A blank
  # user (guest) returns early with no abilities granted.
  #
  # @param user [User, nil] the signed in user, or nil for guests
  def initialize(user)
    return if user.blank?

    # ---------------------------------------------------------------
    # Baseline: every authenticated user
    # ---------------------------------------------------------------
    can :read, :global_purchases

    student_permissions(user) if user.student?

    academic_lead_permissions(user) if user.academic_lead?

    academic_coordinator_permissions if user.academic_coordinator?

    safety_permissions if user.safety_team?

    safety_permissions if user.safety_coordinator?

    finance_permissions if user.finance_team?

    finance_permissions if user.finance_coordinator?

    cca_technician_permissions if user.cca_technician?

    system_admin_permissions if user.system_admin?

    return unless user.global_manager?

    global_manager_permissions
  end

  private

  # =================================================================
  # Student permissions
  # =================================================================
  def student_permissions(user)
    cca_ids = user.cca_ids

    # View own CCA purchases — full details (REQ-12)
    can :read, Purchase, cca_id: cca_ids

    # View own CCA team members (REQ-07, REQ-08)
    can :read, AcademicAccess, cca_id: cca_ids
    can :read, Cca, id: cca_ids

    # --- Requires completed finance training---
    if user.finance_trained?
      # Students with no CCA membership cannot create purchases. The
      # cca_id: cca_ids condition would be `cca_id: []`, which blocks
      # instance-level checks but NOT class-level `can?(:create, Purchase)`,
      # so the "New Request" button still renders. Guard explicitly.
      can :create, Purchase, cca_id: cca_ids if cca_ids.any? && user.finance_trained?
      can :read, Purchase, requestor_id: user.id

      # Edit own requests before ordered (REQ-20)
      can :update, Purchase do |purchase|
        purchase.requestor_id == user.id &&
          Purchase.editable_statuses.include?(purchase.current_stage) &&
          !purchase.terminal?
      end

      # Withdraw own requests before ordered (REQ-21)
      can :withdraw, Purchase do |purchase|
        purchase.requestor_id == user.id &&
          Purchase.withdrawable_statuses.include?(purchase.current_stage) &&
          !purchase.terminal?
      end
    end

    # Finance Officer: view own CCA budget (REQ-06, REQ-30)
    if user.cca_roles.include?(RoleTypeAcademic::FINANCE_OFFICER)
      can :read, Budget, cca_id: cca_ids
      can :read, :cca_budget, cca_id: cca_ids
    end

    elevated_ids = user.elevated_cca_ids
    can :takeover, Purchase do |purchase|
      elevated_ids.include?(purchase.cca_id) && !purchase.terminal?
    end

    # REQ-15A: a Project Lead can change the priority weighting of a
    # request in their own CCA, while it is still active.
    can :prioritise, Purchase do |purchase|
      user.project_lead_cca_ids.include?(purchase.cca_id) && !purchase.terminal?
    end
  end

  # =================================================================
  # Academic Lead — view-only for assigned CCAs (REQ-07, REQ-30)
  # =================================================================
  def academic_lead_permissions(user)
    can :read, Cca, id: user.led_cca_ids
    can :read, AcademicAccess, cca_id: user.led_cca_ids
    can :read, Purchase, cca_id: user.led_cca_ids
    can :read, Budget, cca_id: user.led_cca_ids
    can :read, :cca_budget, cca_id: user.led_cca_ids
  end

  # =================================================================
  # Academic Coordinator — view-only across all CCAs (Section 3.2)
  # =================================================================
  def academic_coordinator_permissions
    can :read, Cca
    can :read, AcademicAccess
    can :read, Purchase
    can :read, Budget
    can :read, :cca_budget
  end

  # =================================================================
  # Safety Team and Safety Coordinator (Section 3.3)
  # No tiered access — all safety staff have equal permissions.
  # =================================================================
  def safety_permissions
    can :read, Cca
    can :read, AcademicAccess
    can :read, Purchase
    can :read, Budget
    can :read, Supplier
    can :read, :analytics_dashboard
    can :read, :audit_trail

    # Safety stage actions (REQ-14, REQ-17)
    can :approve,           Purchase, current_step: { stage: Stage::MEE_SAFETY_REVIEW }
    can :decline,           Purchase, current_step: { stage: Stage::MEE_SAFETY_REVIEW }
    can :request_more_info, Purchase, current_step: { stage: Stage::MEE_SAFETY_REVIEW }
    can :send_back,         Purchase, current_step: { stage: Stage::MEE_SAFETY_REVIEW }
    can :escalate,          Purchase, current_step: { stage: Stage::MEE_SAFETY_REVIEW }

    # Mark safety training complete (REQ-33)
    can :read,          TrainingModule
    can :read,          AssignedTraining
    can :manage,        AssignedTraining, training_module: { training_type: TrainingType::SAFETY }
    can :mark_complete, AssignedTraining, training_module: { training_type: TrainingType::SAFETY }

    export_permissions
  end

  # =================================================================
  # Finance Team and Finance Coordinator (Section 3.3)
  # =================================================================
  def finance_permissions
    can :read, Cca
    can :read, AcademicAccess
    can :read, Purchase
    can :read, Budget
    can :read, Supplier
    can :read, :cca_budget
    can :read, :analytics_dashboard
    can :read, :audit_trail

    # Finance stage actions (REQ-14, REQ-17)
    can :approve,           Purchase, current_step: { stage: Stage::MEE_FINANCE_REVIEW }
    can :decline,           Purchase, current_step: { stage: Stage::MEE_FINANCE_REVIEW }
    can :request_more_info, Purchase, current_step: { stage: Stage::MEE_FINANCE_REVIEW }
    can :send_back,         Purchase, current_step: { stage: Stage::MEE_FINANCE_REVIEW }
    # edge case: finance can pull an approved, but not yet ordered
    # request back to finance review to free committed budget for a more
    # valuable request.
    can :send_back, Purchase, current_step: { stage: Stage::ORDER_APPROVED }
    can :escalate,          Purchase, current_step: { stage: Stage::MEE_FINANCE_REVIEW }

    # Budget management — no coordinator approval needed (REQ-28, REQ-30)
    can :manage, Budget
    can :manage, :cca_budget

    # Import trusted supplier list via CSV (REQ-10)
    can :import, Supplier
    can :manage, Supplier

    # Finance Staff should still have access to all information
    can :read, TrainingModule
    can :read, AssignedTraining

    export_permissions
  end

  # =================================================================
  # CCA Technician (Section 3.3)
  # =================================================================
  def cca_technician_permissions
    can :read, Cca
    can :read, AcademicAccess
    can :read, Purchase
    can :read, Budget
    can :read, Supplier
    can :read, :analytics_dashboard
    can :read, :audit_trail

    # Order placement (REQ-24)
    can :mark_ordered,          Purchase, current_step: { stage: Stage::ORDER_APPROVED }

    # Unable to order — sends back to finance for review
    can :mark_unable_to_order,  Purchase, current_step: { stage: Stage::ORDER_APPROVED }

    # Decline at order stage — used when an order is impossible to make
    can :decline,               Purchase, current_step: { stage: Stage::ORDER_APPROVED }

    # CCA academic access management (REQ-04)
    # Client requested change, CCA management now only for system admins
    # can :manage, AcademicAccess

    # Mark training completion (REQ-33)
    can :read,          TrainingModule
    can :manage,        AssignedTraining
    can :mark_complete, AssignedTraining

    export_permissions
  end

  # =================================================================
  # MEE Admin / System Administrator (Section 3.3)
  # =================================================================
  def system_admin_permissions
    # Admin management
    can :manage, User
    can :manage, Cca
    can :manage, AcademicAccess
    can :manage, StaffAccess
    can :assign_role, User
    can :manage, TeamRole

    # Training management (REQ-32, REQ-33, REQ-34)
    can :manage,        TrainingModule
    can :manage,        AssignedTraining
    can :mark_complete, AssignedTraining

    # View all data for admin purposes
    can :read, Cca
    can :read, Purchase
    can :read, AcademicAccess
    can :read, User
    can :read, Supplier
    can :read, :audit_trail
    can :read, :analytics_dashboard

    # Supplier Import
    can :import, Supplier
    can :manage, Supplier

    export_permissions
  end

  # =================================================================
  # Global Read-Only Manager (Section 3.4, REQ-40)
  # =================================================================
  def global_manager_permissions
    can :read, :global_manager_dashboard
    can :export, :global_manager_report
    can :read, Cca
    can :read, Purchase
    can :read, Budget
    can :read, :cca_budget
    can :read, Supplier
    can :read, User
    can :read, TrainingModule
    can :read, AssignedTraining
    can :read, :audit_trail

    export_permissions
  end

  private

  def export_permissions
    # Allow all MEE staff to export data
    can :export, Supplier
    can :export, Cca
    can :export, Item
  end
end
