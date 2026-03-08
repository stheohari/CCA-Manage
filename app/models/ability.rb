# frozen_string_literal: true

# Permissions for the CCA Management System (REQ-03).
#
# Role reference (Section 3 of requirements):
#   Students:             member of exactly one CCA; elevated roles: finance_officer, safety_officer, project_lead
#   Academic Lead:        oversees assigned CCA(s), view-only
#   Academic Coordinator: view-only across all CCAs
#   Safety Coordinator:   safety stage approvals (no tiered access)
#   Finance Coordinator:  finance stage approvals, budget management
#   CCA Technician:       order placement, CCA admin
#   System Administrator: role/training/membership admin
#   Global Manager:       read-only summary dashboards (stretch goal)
#
# Model names referenced here will be created by T-02/T-03 (Conrad & Saul).
# This file is safe to merge independently — CanCanCan resolves model names at runtime.

class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user.present?

    # ---------------------------------------------------------------
    # Baseline: every authenticated user (REQ-02, REQ-13)
    # ---------------------------------------------------------------
    # Global purchases view - limited fields enforced at controller/view layer
    can :read, :global_purchases

    # Own notifications
    can :read,   Notification, user_id: user.id
    can :update, Notification, user_id: user.id  # mark read

    # ---------------------------------------------------------------
    # Students (REQ-03, Section 3.1)
    # ---------------------------------------------------------------
    if user.student?
      student_permissions(user)
    end

    # ---------------------------------------------------------------
    # Academic Lead (REQ-07, REQ-08, REQ-30)
    # ---------------------------------------------------------------
    if user.academic_lead?
      academic_lead_permissions(user)
    end

    # ---------------------------------------------------------------
    # Academic Coordinator (Section 3.2)
    # ---------------------------------------------------------------
    if user.academic_coordinator?
      academic_coordinator_permissions
    end

    # ---------------------------------------------------------------
    # Safety Coordinator (Section 3.3 — no tiered access)
    # ---------------------------------------------------------------
    if user.safety_coordinator?
      safety_coordinator_permissions
    end

    # ---------------------------------------------------------------
    # Finance Coordinator (Section 3.3)
    # ---------------------------------------------------------------
    if user.finance_coordinator?
      finance_coordinator_permissions
    end

    # ---------------------------------------------------------------
    # CCA Technician (Section 3.3)
    # ---------------------------------------------------------------
    if user.cca_technician?
      cca_technician_permissions
    end

    # ---------------------------------------------------------------
    # System Administrator (Section 3.3)
    # ---------------------------------------------------------------
    if user.system_admin?
      system_admin_permissions
    end

    # ---------------------------------------------------------------
    # Global Manager — stretch goal (Section 3.4, REQ-40)
    # ---------------------------------------------------------------
    if user.global_manager?
      global_manager_permissions
    end
  end

  private

  # =================================================================
  # Student permissions
  # =================================================================
  def student_permissions(user)
    cca_id = user.cca_id

    # View own CCA purchases — full details (REQ-12)
    can :read, PurchaseRequest, cca_id: cca_id

    # View own CCA team members (REQ-07, REQ-08)
    can :read, Membership, cca_id: cca_id
    can :read, Cca, id: cca_id

    # --- Requires completed finance training (REQ-09, REQ-26) ---
    if user.finance_trained?
      # Submit purchase requests for own CCA
      can :create, PurchaseRequest, cca_id: cca_id

      # View own requests and status (REQ-11)
      can :read, PurchaseRequest, requestor_id: user.id

      # Edit own requests before "Ordered" (REQ-20)
      can :update, PurchaseRequest, requestor_id: user.id, status: PurchaseRequest.editable_statuses

      # Withdraw own requests before "Ordered" (REQ-21)
      can :withdraw, PurchaseRequest, requestor_id: user.id, status: PurchaseRequest.withdrawable_statuses
    end

    # Finance Officer: view own CCA budget (REQ-06, REQ-30)
    if user.cca_role == 'finance_officer'
      can :read, BudgetCode, cca_id: cca_id
      can :read, :cca_budget, cca_id: cca_id
    end

    # Elevated roles: take over another student's request (REQ-22)
    if user.cca_role.in?(%w[finance_officer safety_officer project_lead]) && user.finance_trained?
      can :takeover, PurchaseRequest, cca_id: cca_id
    end
  end

  # =================================================================
  # Academic Lead — view-only for assigned CCAs (REQ-07, REQ-30)
  # =================================================================
  def academic_lead_permissions(user)
    can :read, Cca, id: user.led_cca_ids
    can :read, Membership, cca_id: user.led_cca_ids
    can :read, PurchaseRequest, cca_id: user.led_cca_ids
    can :read, BudgetCode, cca_id: user.led_cca_ids
    can :read, :cca_budget, cca_id: user.led_cca_ids
  end

  # =================================================================
  # Academic Coordinator — view-only across all CCAs (Section 3.2)
  # =================================================================
  def academic_coordinator_permissions
    can :read, Cca
    can :read, Membership
    can :read, PurchaseRequest
    can :read, BudgetCode
    can :read, :cca_budget
  end

  # =================================================================
  # Safety Coordinator (Section 3.3)
  # No tiered access — all members have equal permissions.
  # =================================================================
  def safety_coordinator_permissions
    # View all data
    can :read, Cca
    can :read, Membership
    can :read, PurchaseRequest
    can :read, BudgetCode
    can :read, :analytics_dashboard

    # Safety stage actions (REQ-14, REQ-17)
    can :approve,            PurchaseRequest, status: 'safety_review'
    can :decline,            PurchaseRequest, status: 'safety_review'
    can :request_more_info,  PurchaseRequest, status: 'safety_review'
    can :send_back,          PurchaseRequest, status: 'safety_review'
    can :escalate,           PurchaseRequest, status: 'safety_review'

    # Mark safety training complete (REQ-33)
    can :mark_safety_training, TrainingRecord
  end

  # =================================================================
  # Finance Coordinator (Section 3.3)
  # =================================================================
  def finance_coordinator_permissions
    # View all data
    can :read, Cca
    can :read, Membership
    can :read, PurchaseRequest
    can :read, BudgetCode
    can :read, :cca_budget
    can :read, :analytics_dashboard

    # Finance stage actions (REQ-14, REQ-17)
    can :approve,            PurchaseRequest, status: 'finance_review'
    can :decline,            PurchaseRequest, status: 'finance_review'
    can :request_more_info,  PurchaseRequest, status: 'finance_review'
    can :send_back,          PurchaseRequest, status: 'finance_review'
    can :escalate,           PurchaseRequest, status: 'finance_review'

    # Budget management — no coordinator approval needed (REQ-28, REQ-30)
    can :manage, BudgetCode
    can :manage, :cca_budget

    # Import trusted supplier list via CSV (REQ-10)
    can :import, Supplier
  end

  # =================================================================
  # CCA Technician (Section 3.3)
  # =================================================================
  def cca_technician_permissions
    # View all data
    can :read, Cca
    can :read, Membership
    can :read, PurchaseRequest
    can :read, BudgetCode
    can :read, :analytics_dashboard

    # Order placement (REQ-24)
    can :mark_ordered,          PurchaseRequest, status: 'approved'

    # Unable to order — stock shortage (REQ-25)
    can :mark_unable_to_order,  PurchaseRequest, status: 'approved'

    # CCA membership management (REQ-04)
    can :manage, Membership

    # Mark training completion (REQ-33)
    can :mark_finance_training, TrainingRecord
    can :mark_safety_training,  TrainingRecord
  end

  # =================================================================
  # System Administrator (Section 3.3)
  # =================================================================
  def system_admin_permissions
    # Membership management (REQ-04)
    can :manage, Membership

    # Role assignment for students and staff (REQ-06)
    can :assign_role, User

    # Training management (REQ-32, REQ-33, REQ-34)
    can :mark_finance_training, TrainingRecord
    can :manage,                TrainingType

    # View all data for admin purposes
    can :read, Cca
    can :read, PurchaseRequest
    can :read, Membership
    can :read, User
  end

  # =================================================================
  # Global Manager — stretch goal (Section 3.4, REQ-40)
  # Read-only summary dashboards and exportable reports.
  # =================================================================
  def global_manager_permissions
    can :read, :global_manager_dashboard
    can :export, :global_manager_report
    can :read, Cca
    can :read, PurchaseRequest
    can :read, BudgetCode
    can :read, :cca_budget
  end
end
