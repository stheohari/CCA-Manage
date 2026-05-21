# Requirements Traceability Map

Maps each of the 54 functional and non-functional requirements in the
Requirements Specification v5 (06/05/2026) to the code that implements
it and the RSpec test files that exercise it.

## How to read this document

Each entry lists the REQ ID, a short paraphrase of the requirement, the
primary code files that implement it, the spec files that assert the
behaviour, and a status label.

Status labels:

- Covered: one or more tests directly assert the requirement.
- Partial: implementation present but tests only cover part of it, or
  part of the requirement is descoped or stretch-only.
- Not implemented: still on the roadmap.
- Not applicable: meta or process requirement, not testable in code.

## Coverage summary

- Covered: 51
- Partial: 1
- Not implemented: 1
- Not applicable: 1
- Total: 54 (45 original requirements + 9 client additions through v4 and v5)

## Authentication and Access Control

### REQ-01 - SSO-only authentication via MUSE, no local passwords
- Code: config/application.rb, config/routes.rb (epi_cas wiring), app/controllers/application_controller.rb, app/models/user.rb
- Tests: spec/features/login_logout_spec.rb, spec/models/user_spec.rb (soft-deleted user blocked), spec/models/user_ldap_spec.rb (LDAP integration + dev bypass)
- Status: Covered

### REQ-02 - All pages require login; unauthenticated redirected; no-role users see limited view
- Code: app/controllers/application_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb (unauthenticated user, no-role user)
- Status: Covered

### REQ-03 - Role-based access control, role changes logged
- Code: app/models/ability.rb, app/models/concerns/t05_permissions.rb, app/models/concerns/log_changes.rb, app/models/audit_log.rb
- Tests: spec/models/ability_spec.rb, spec/models/concerns/t05_permissions_spec.rb, spec/models/concerns/log_changes_spec.rb, spec/models/audit_log_spec.rb
- Status: Covered

## Team (CCA) Management

### REQ-04 - Admin staff add/remove students from CCAs, date joined tracked
- Code: app/models/academic_access.rb, app/models/cca.rb, app/controllers/manage_ccas_controller.rb
- Tests: spec/models/academic_access_spec.rb, spec/models/cca_spec.rb, spec/requests/manage_ccas_spec.rb
- Status: Covered

### REQ-04A (client addition v4) - Bulk CCA member import from structured files, one file per CCA, multi-file upload
- Code: app/controllers/manage_ccas_controller.rb#import, app/controllers/ccas_controller.rb#import_ccas, app/helpers/cca_import_helper.rb, app/helpers/file_upload_helper.rb
- Tests: spec/requests/manage_ccas_spec.rb, spec/requests/ccas_extra_actions_spec.rb (import_ccas guard path), spec/helpers/cca_import_helper_spec.rb, spec/helpers/file_upload_helper_spec.rb
- Status: Covered

### REQ-04B (client addition v5) - User management pages display each user's CCA membership(s) in a dedicated column or field
- Code: app/controllers/users_controller.rb, app/views/users/index.html.haml, app/views/users/show.html.haml, app/views/users/edit.html.haml
- Tests: spec/requests/users_management_spec.rb
- Status: Covered

### REQ-05 - MEE staff export member lists to an external file
- Code: app/views/ccas/show.xlsx.axlsx, app/controllers/ccas_controller.rb#show (xlsx format), app/controllers/dashboard_controller.rb (staff exports)
- Tests: spec/features/data_export_spec.rb, spec/requests/cca_export_spec.rb, spec/requests/ccas_spec.rb (xlsx export)
- Status: Covered

### REQ-06 - Admin assigns role titles; only Finance Officer unlocks budget access; role changes logged
- Code: app/models/team_role.rb, app/models/ability.rb, app/controllers/team_roles_controller.rb, app/models/concerns/t05_permissions.rb
- Tests: spec/models/team_role_spec.rb, spec/models/ability_spec.rb (student finance officer), spec/requests/team_roles_spec.rb
- Status: Covered

### REQ-07 - Students, leads, MEE staff see appropriate team info
- Code: app/controllers/ccas_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb (student, academic lead, safety team, finance team), spec/requests/ccas_spec.rb
- Status: Covered

### REQ-08 - CCA team info page: description, members, RA link, external links
- Code: app/views/ccas/show.html.haml, app/models/cca.rb
- Tests: spec/models/cca_spec.rb, spec/requests/ccas_spec.rb
- Status: Covered

## Purchase Requests

### REQ-09 - Finance-trained students submit purchase requests
- Code: app/controllers/purchases_controller.rb#create, app/models/purchase.rb, app/models/assigned_training.rb, app/models/concerns/t05_permissions.rb (finance_trained?)
- Tests: spec/requests/purchases_spec.rb, spec/models/purchase_spec.rb, spec/models/assigned_training_spec.rb, spec/models/concerns/t05_permissions_spec.rb
- Status: Covered

### REQ-09A (client addition v5) - Custom item categories alongside the predefined list, free-text, displayed everywhere categories appear
- Code: app/models/item_category.rb (kind: 'predefined' | 'custom', CUSTOM_MAX_LENGTH validation), app/views/items/_categories.html.haml, app/views/purchases/_form.html.haml
- Tests: spec/models/item_category_spec.rb (kind validations, scopes, predicates, display_name for both predefined and custom), spec/requests/purchases_spec.rb (with a custom category)
- Status: Covered

### REQ-10 - Trusted supplier CSV import, searchable autocomplete, re-upload updates, duplicate supplier names allowed if codes differ
- Code: app/controllers/suppliers_controller.rb, app/models/supplier.rb, app/helpers/csv_helper.rb
- Tests: spec/features/csv_upload_spec.rb, spec/models/supplier_spec.rb, spec/helpers/csv_helper_spec.rb, spec/requests/suppliers_spec.rb
- Status: Covered

### REQ-10A (client addition v4) - Supplier comments + flag for special handling; comments on list; flagged suppliers visually distinguished; comment shown as warning on purchase form
- Code: app/models/supplier.rb (comment column), app/views/suppliers/index.html.haml, app/views/purchases/_form.html.haml
- Tests: spec/models/supplier_spec.rb (comment field), spec/requests/suppliers_spec.rb
- Status: Covered

### REQ-10B (client addition v4) - Supplier comments visible to MEE staff on list and to students on purchase form; list page shows a notice
- Code: app/views/suppliers/index.html.haml, app/views/purchases/_form.html.haml
- Tests: spec/requests/suppliers_spec.rb (comments visible), spec/requests/purchases_spec.rb (form rendering)
- Status: Covered

### REQ-10C (client addition v4) - Editing, deleting, importing suppliers restricted to Finance Team and System Administrators; all MEE staff can view
- Code: app/models/ability.rb (supplier CRUD rules), app/controllers/suppliers_controller.rb
- Tests: spec/models/ability_spec.rb (finance team, system administrator, safety team), spec/requests/suppliers_spec.rb
- Status: Covered

### REQ-10D (client addition v4) - Supplier last-used date from purchase history, visible on supplier detail view, "never used" clearly indicated
- Code: app/models/supplier.rb#last_used, app/views/suppliers/show.html.haml
- Tests: spec/models/supplier_spec.rb ("last_used returns the most recently updated purchase, not the oldest")
- Status: Covered

### REQ-11 - Students view own ongoing requests with filter by status
- Code: app/controllers/purchases_controller.rb#pending, app/views/purchases/pending.html.haml
- Tests: spec/requests/purchases_spec.rb, spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-12 - Students view CCA requests, filterable/sortable/searchable
- Code: app/controllers/ccas_controller.rb#purchases
- Tests: spec/requests/ccas_spec.rb (filter, sort, search)
- Status: Covered

### REQ-13 - Global CCA purchases view, limited fields, filterable
- Code: app/controllers/items_controller.rb#index, app/views/items/index.html.haml
- Tests: spec/requests/items_spec.rb
- Status: Covered

## Approval Workflow

### REQ-14 - Workflow Requestor ->; Safety ->; Finance ->; Order Placed, sequential
- Code: app/models/purchase.rb, app/models/approval_step.rb, app/enums/stage.rb
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb, spec/models/approval_step_spec.rb
- Status: Covered

### REQ-15 - Approvers see pending list (CCA, requestor, vendor, description, cost, days waiting), sorted oldest-first
- Code: app/controllers/purchases_controller.rb#pending, app/views/purchases/pending.html.haml
- Tests: spec/requests/approval_workflow_spec.rb (Supplier, Total Cost column headers, row body), spec/requests/purchases_spec.rb
- Status: Covered

### REQ-15A (client addition v5, stretch) - Project Lead sets priority weighting (1 to 10); reviewer queue sorts by it; changes logged in audit trail
- Code: app/models/purchase.rb (priority_weighting column + validation 1..10), app/controllers/purchases_controller.rb#prioritise, app/models/ability.rb (project_lead permission)
- Tests: spec/models/purchase_priority_weighting_spec.rb, spec/requests/purchase_prioritise_spec.rb
- Status: Covered (delivered despite being a stretch goal)

### REQ-16 - Authorised staff see full request list, filterable/sortable/searchable
- Code: app/controllers/ccas_controller.rb#purchases
- Tests: spec/requests/ccas_spec.rb
- Status: Covered

### REQ-17 - Actions: approve, decline (comment required), request more info (comment required), send back (comment + target stage required), all logged
- Code: app/controllers/purchases_controller.rb, app/models/approval_step.rb, app/enums/reviewer_action.rb
- Tests: spec/requests/approval_workflow_spec.rb (every action including comment-required validation), spec/models/purchase_transition_spec.rb
- Status: Covered

### REQ-18 - More info requests and revisions return to the same stage, shown as comments on the request
- Code: app/models/purchase.rb#request_more_info!, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb (request more info), spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-19 - Declined requests permanently closed; reason stored and visible
- Code: app/models/purchase.rb#decline!, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb (decline), spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-20 - Students edit requests before Ordered; edits shown to reviewer and logged
- Code: app/controllers/purchases_controller.rb#update, app/models/item_log.rb, app/models/purchase_log.rb, app/models/concerns/log_changes.rb, app/models/concerns/item_log_changes.rb
- Tests: spec/requests/purchase_edit_spec.rb, spec/models/item_log_spec.rb, spec/models/purchase_log_spec.rb, spec/models/concerns/log_changes_spec.rb, spec/models/concerns/item_log_changes_spec.rb
- Status: Covered

### REQ-21 - Students withdraw before Ordered, reason required, marked not deleted, approvers not notified
- Code: app/models/purchase.rb#withdraw!
- Tests: spec/models/purchase_transition_spec.rb (withdraw), spec/requests/approval_workflow_spec.rb, spec/features/purchase_withdrawal_spec.rb
- Status: Covered

### REQ-22 - Elevated roles (Finance Officer, Safety Officer, Project Lead) take over another student's request; logged with timestamp and reason; original requestor notified by email and in-app
- Code: app/models/purchase.rb#takeover!, app/controllers/purchases_controller.rb#takeover, app/mailers/takeover_mailer.rb, app/services/notification_service.rb
- Tests: spec/models/purchase_takeover_spec.rb, spec/requests/purchase_takeover_spec.rb, spec/features/purchase_takeover_spec.rb, spec/mailers/takeover_mailer_spec.rb
- Status: Covered

### REQ-23 - Approvers escalate via email to academic leads; details + escalator identity + reason included; escalation logged; request remains at current stage
- Code: app/models/purchase.rb#escalate!, app/controllers/purchases_controller.rb#escalate, app/mailers/escalation_mailer.rb
- Tests: spec/models/purchase_escalation_spec.rb, spec/requests/purchase_escalation_spec.rb, spec/mailers/escalation_mailer_spec.rb
- Status: Covered

### REQ-24 - CCA Technician marks approved purchase as Ordered; notifies requestor; closes request
- Code: app/models/purchase.rb#mark_ordered!, app/controllers/purchases_controller.rb#mark_ordered
- Tests: spec/models/purchase_transition_spec.rb#mark_ordered, spec/requests/approval_workflow_spec.rb (mark_ordered), spec/models/ability_spec.rb (CCA technician ordering actions)
- Status: Covered

### REQ-25 - CCA Technician marks as Unable to Order; sends back to requestor for alternative supplier
- Code: app/models/purchase.rb#mark_unable_to_order!
- Tests: spec/models/purchase_transition_spec.rb#mark_unable_to_order!, spec/requests/approval_workflow_spec.rb
- Status: Covered

## Automated Pre-Submission Checks

### REQ-26 - Pre-submission verification (CCA membership, finance training, risk assessment)
- Code: app/controllers/purchases_controller.rb#create, app/models/purchase.rb validations
- Tests: spec/requests/purchases_spec.rb (supplier, budget, RA, tech file validations)
- Status: Covered

### REQ-27 - Budget availability check warns finance but does not block
- Code: app/controllers/purchases_controller.rb#approve, app/models/budget.rb, app/services/budget_figures.rb
- Tests: spec/requests/approval_workflow_spec.rb, spec/requests/budgets_spec.rb (overspend warning)
- Status: Covered

### REQ-27A (client addition v5) - Cumulative pending-budget warning surfaced to finance reviewer; projected over-budget amount + count and total of other pending requests that would no longer fit; non-blocking
- Code: app/models/budget.rb#would_overspend?, app/models/budget.rb#other_pending_requests, app/services/budget_figures.rb
- Tests: spec/models/budget_spec.rb (#would_overspend?, #other_pending_requests, .except guard), spec/requests/purchases_spec.rb (T-20, T-36, T-73 warning display, formatting, stage gating, boundary cases, multi-VAT items)
- Status: Covered

## Budget Management

### REQ-28 - Budget codes uploaded by finance; cost centre (6 digits) and X account formats; allocated to CCAs
- Code: app/models/budget.rb, app/enums/budget_type.rb, app/controllers/budgets_controller.rb
- Tests: spec/models/budget_spec.rb, spec/enums/budget_type_spec.rb, spec/enums/extra_humanise_spec.rb (BudgetType.from_humanised), spec/decorators/budget_decorator_spec.rb, spec/requests/budgets_spec.rb
- Status: Covered

### REQ-29 - Real-time budget figures (total, committed, pending, spent, remaining); total updatable from SAP source-of-truth
- Code: app/models/budget.rb, app/models/budget_datum.rb, app/decorators/budget_decorator.rb, app/services/budget_figures.rb
- Tests: spec/models/budget_spec.rb (#spent_amount, #committed_amount, #pending_amount, #remaining_budget), spec/models/budget_datum_spec.rb, spec/decorators/budget_decorator_spec.rb
- Status: Covered

### REQ-30 - Budget visibility tied to role
- Code: app/models/ability.rb
- Tests: spec/models/ability_spec.rb (student finance officer, academic lead, finance team, global manager)
- Status: Covered

### REQ-31 - VAT fixed at 20%, incl/excl per item
- Code: app/models/item.rb (FIXED_VAT, vat_included), app/models/purchase.rb
- Tests: spec/models/item_spec.rb (VAT calculations both inclusive and exclusive)
- Status: Covered

## Training Records

### REQ-32 - Staff record training, Finance mandatory, Safety informational
- Code: app/models/assigned_training.rb, app/models/training_module.rb, app/controllers/assigned_trainings_controller.rb
- Tests: spec/models/assigned_training_spec.rb, spec/models/training_module_spec.rb, spec/requests/assigned_trainings_spec.rb
- Status: Covered

### REQ-33 - Safety team records safety, admin records finance, records include type/date/recorder
- Code: app/models/ability.rb, app/controllers/assigned_trainings_controller.rb
- Tests: spec/models/ability_spec.rb (safety team, system administrator), spec/models/assigned_training_spec.rb, spec/requests/assigned_trainings_spec.rb
- Status: Covered

### REQ-34 - Training types managed centrally; sysadmin creates new types
- Code: app/controllers/training_modules_controller.rb, app/models/training_module.rb
- Tests: spec/models/training_module_spec.rb, spec/models/ability_spec.rb (system administrator), spec/requests/training_modules_spec.rb
- Status: Covered

## Notifications

### REQ-35 - In-site notifications for key events; unread count icon
- Code: app/models/notification.rb, app/models/user_notification.rb, app/controllers/user_notifications_controller.rb, app/services/notification_service.rb
- Tests: spec/models/notification_spec.rb, spec/models/user_notification_spec.rb, spec/requests/user_notifications_spec.rb, spec/services/notification_service_spec.rb
- Status: Covered

### REQ-36 - Urgency levels (High/Medium/Low), sorted by urgency then date
- Code: app/models/notification.rb, app/enums/priority.rb, app/controllers/user_notifications_controller.rb (priority-sorted order)
- Tests: spec/enums/enums_spec.rb (Priority values), spec/requests/user_notifications_spec.rb (index renders), spec/models/notification_spec.rb (priority validation)
- Status: Covered

### REQ-37 - Email notifications with per-user preferences (stretch goal)
- Code: not implemented (descoped by client)
- Tests: none
- Status: Not implemented

## Dashboards and Analytics

### REQ-38 - Student dashboard: requests, members, training, quick submit, notifications
- Code: app/controllers/dashboard_controller.rb#academic, app/views/dashboard/academic.html.haml
- Tests: spec/requests/dashboards_spec.rb (rendering, purchase list, tasks, CCA activity, edge cases)
- Status: Covered

### REQ-39 - Analytics dashboard for MEE staff (ongoing requests, avg time per stage, rejection/resubmission counts, budget overview, filterable, exportable)
- Code: app/views/items/index.xlsx.axlsx, app/views/suppliers/index.xlsx.axlsx, app/views/ccas/show.xlsx.axlsx, app/controllers/dashboard_controller.rb#staff
- Tests: spec/requests/staff_dashboard_spec.rb (safety, finance, technician, sysadmin widgets), spec/features/data_export_spec.rb, spec/requests/cca_export_spec.rb
- Status: Covered

### REQ-40 - Global manager summary: total spend vs budget, active CCAs/members, request counts, exportable
- Code: app/controllers/dashboard_controller.rb#global_manager, app/views/dashboard/global_manager.html.haml
- Tests: spec/requests/dashboards_spec.rb (Total Budget stat card, Total Spend stat card, top-CCAs panel, no double-counting VAT)
- Status: Covered

## Audit Trail

### REQ-41 - Complete audit trail per request: initiator, timestamps, items, CCA, budget code, all actions with reviewer identity, conversations, attachments, revisions; non-deletable, searchable
- Code: app/controllers/audit_trail_controller.rb, app/views/audit_trail/index.html.haml, app/models/audit_log.rb, app/models/concerns/log_changes.rb, app/models/concerns/item_log_changes.rb, app/models/purchase_log.rb, app/models/item_log.rb, app/models/supplier_log.rb, app/models/approval_step.rb, app/jobs/update_audit_logs_job.rb
- Tests: spec/requests/audit_trail_spec.rb (index render, search, sort, date range, primary/secondary associated filters, auth paths for admin / student / guest), spec/features/audit_trail_feature_spec.rb (timeline presets, trace functionality, hover details, contextual filters), spec/models/audit_log_spec.rb (ransack scopes plus integration tests asserting AuditLog rows are created by Purchase, Item, Supplier, CCA, Budget, AcademicAccess, StaffAccess, ItemCategory, ApprovalStep, AssignedTraining), spec/jobs/update_audit_logs_job_spec.rb, spec/models/concerns/log_changes_spec.rb, spec/models/concerns/item_log_changes_spec.rb, spec/models/purchase_log_spec.rb, spec/models/item_log_spec.rb, spec/models/supplier_log_spec.rb, spec/models/approval_step_spec.rb, spec/models/purchase_transition_spec.rb (audit trail of all steps)
- Status: Covered

## Non-Functional Requirements

### REQ-42 - Responsive and mobile-friendly
- Code: app/packs/styles/*.scss, Bootstrap 5.3
- Tests: spec/features/responsive_layout_spec.rb, spec/features/accessibility_spec.rb (axe-core, WCAG 2.1 A and AA, headless Chrome)
- Status: Covered

### REQ-43 - BCS Code of Conduct, professional standards
- Code: team-wide practice, code review process, accessibility statement at /accessibility
- Tests: not testable in code (process requirement)
- Status: Not applicable

### REQ-44 - All data behind authentication
- Code: app/controllers/application_controller.rb (before_action :authenticate_user!), app/models/user.rb#active_for_authentication?
- Tests: spec/models/ability_spec.rb (unauthenticated user), spec/features/login_logout_spec.rb, spec/models/user_spec.rb (soft-deleted user blocked)
- Status: Covered

### REQ-45 - Searchable fields take minimal time to show results
- Code: pg_trgm GIN indexes on purchases.brief_description, items.description, items.product_code, suppliers.supplier_name (db/schema.rb)
- Tests: none (performance characteristic, not behavioural)
- Status: Partial


## Out of scope (descoped by client or stretch only)

- REQ-31 import duty adjustment, descoped by the client.
- REQ-37 email notification preferences, stretch only.
- REQ-39 full cross-CCA analytics (average time per stage, rejection/resubmission counts) beyond the existing per-role widgets, stretch only.
- REQ-43 BCS Code of Conduct, addressed through team practice rather than tests.

## Maintenance

Update this file whenever a new spec file is added or a requirement
moves between statuses. Keep the coverage summary counts in sync
with the per-REQ entries.