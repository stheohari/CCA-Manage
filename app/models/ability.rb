# frozen_string_literal: true

# Permissions for the CCA Management System (REQ-03).
#
# Role reference (Section 3 of requirements):
#   Students:             member of one or more CCAs; elevated roles: finance_officer, safety_officer, project_lead
#   Academic Lead:        oversees assigned CCA(s), view-only
#   Academic Coordinator: view-only across all CCAs
#   Safety Coordinator:   safety stage approvals (no tiered access)
#   Finance Coordinator:  finance stage approvals, budget management
#   CCA Technician:       order placement, CCA admin
#   System Administrator: role/training/access admin
#   Global Manager:       read-only summary dashboards (stretch goal)

class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user.present?

    # ---------------------------------------------------------------
    # Baseline: every authenticated user (REQ-02, REQ-13)
    # ---------------------------------------------------------------
    # Global suppliers view - limited fields enforced at controller/view layer
    can :read, :global_purchases

    # Own notifications
    can :read,   Notification, user_id: user.id
    can :update, Notification, user_id: user.id

    if user.student?
      student_permissions(user)
    end

    if user.academic_lead?
      academic_lead_permissions(user)
    end

    if user.academic_coordinator?
      academic_coordinator_permissions
    end

    if user.safety_coordinator?
      safety_coordinator_permissions
    end

    if user.finance_coordinator?
      finance_coordinator_permissions
    end

    if user.cca_technician?
      cca_technician_permissions
    end

    if user.system_admin?
      system_admin_permissions
    end

    if user.global_manager?
      global_manager_permissions
    end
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

    # --- Requires completed finance training (REQ-09, REQ-26) ---
    if user.finance_trained?
      can :create, Purchase, cca_id: cca_ids
      can :read, Purchase, requestor_id: user.id
      can :update, Purchase, requestor_id: user.id, status: Purchase.editable_statuses
      can :withdraw, Purchase, requestor_id: user.id, status: Purchase.withdrawable_statuses
    end

    # Finance Officer: view own CCA budget (REQ-06, REQ-30)
    if user.cca_roles.include?(RoleTypeAcademic::FINANCE_OFFICER)
      can :read, Budget, cca_id: cca_ids
      can :read, :cca_budget, cca_id: cca_ids
    end

    # Elevated roles: take over another student's request (REQ-22)
    elevated_roles = [RoleTypeAcademic::FINANCE_OFFICER, RoleTypeAcademic::SAFETY_OFFICER, RoleTypeAcademic::PROJECT_LEAD]
    if (user.cca_roles & elevated_roles).any? && user.finance_trained?
      can :takeover, Purchase, cca_id: cca_ids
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
  # Safety Coordinator (Section 3.3)
  # No tiered access — all members have equal permissions.
  # =================================================================
  def safety_coordinator_permissions
    can :read, Cca
    can :read, AcademicAccess
    can :read, Purchase
    can :read, Budget
    can :read, :analytics_dashboard

    # Safety stage actions (REQ-14, REQ-17)
    can :approve,            Purchase, status: Stage::MEE_SAFETY_REVIEW
    can :decline,            Purchase, status: Stage::MEE_SAFETY_REVIEW
    can :request_more_info,  Purchase, status: Stage::MEE_SAFETY_REVIEW
    can :send_back,          Purchase, status: Stage::MEE_SAFETY_REVIEW
    can :escalate,           Purchase, status: Stage::MEE_SAFETY_REVIEW

    # Mark safety training complete (REQ-33)
    can :mark_safety_training, AssignedTraining
  end

  # =================================================================
  # Finance Coordinator (Section 3.3)
  # =================================================================
  def finance_coordinator_permissions
    can :read, Cca
    can :read, AcademicAccess
    can :read, Purchase
    can :read, Budget
    can :read, :cca_budget
    can :read, :analytics_dashboard

    # Finance stage actions (REQ-14, REQ-17)
    can :approve,            Purchase, status: Stage::MEE_FINANCE_REVIEW
    can :decline,            Purchase, status: Stage::MEE_FINANCE_REVIEW
    can :request_more_info,  Purchase, status: Stage::MEE_FINANCE_REVIEW
    can :send_back,          Purchase, status: Stage::MEE_FINANCE_REVIEW
    can :escalate,           Purchase, status: Stage::MEE_FINANCE_REVIEW

    # Budget management — no coordinator approval needed (REQ-28, REQ-30)
    can :manage, Budget
    can :manage, :cca_budget

    # Import trusted supplier list via CSV (REQ-10)
    can :import, Supplier
  end

  # =================================================================
  # CCA Technician (Section 3.3)
  # =================================================================
  def cca_technician_permissions
    can :read, Cca
    can :read, AcademicAccess
    can :read, Purchase
    can :read, Budget
    can :read, :analytics_dashboard

    # Order placement (REQ-24)
    can :mark_ordered,          Purchase, status: Stage::ORDER_APPROVED

    # Unable to order — stock shortage (REQ-25)
    can :mark_unable_to_order,  Purchase, status: Stage::ORDER_APPROVED

    # CCA academic access management (REQ-04)
    can :manage, AcademicAccess

    # Mark training completion (REQ-33)
    can :mark_finance_training, AssignedTraining
    can :mark_safety_training,  AssignedTraining
  end

  # =================================================================
  # System Administrator (Section 3.3)
  # =================================================================
  def system_admin_permissions
    can :manage, AcademicAccess
    can :assign_role, User

    # Training management (REQ-32, REQ-33, REQ-34)
    can :mark_finance_training, AssignedTraining
    can :manage,                TrainingModule

    # View all data for admin purposes
    can :read, Cca
    can :read, Purchase
    can :read, AcademicAccess
    can :read, User
  end

  # =================================================================
  # Global Manager — stretch goal (Section 3.4, REQ-40)
  # =================================================================
  def global_manager_permissions
    can :read, :global_manager_dashboard
    can :export, :global_manager_report
    can :read, Cca
    can :read, Purchase
    can :read, Budget
    can :read, :cca_budget
  end
end
