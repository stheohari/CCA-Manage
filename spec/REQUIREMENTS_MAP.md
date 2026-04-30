# Requirements Traceability Map

Maps each of the 45 functional and non-functional requirements in the
signed Requirements Specification v3 (26/03/2026) to the code that
implements it and the RSpec test files that exercise it.

## How to read this document

Each entry lists the REQ ID, a short paraphrase of the requirement, the
primary code files that implement it, the spec files that assert the
behaviour, and a status label.

Status labels:

- Covered: one or more tests directly assert the requirement.
- Partial: implementation present but tests only cover part of it.
- Not tested: implemented but no test coverage yet.
- Not implemented: still on the roadmap.

## Coverage summary

- Covered: 34
- Partial: 4
- Not tested: 3
- Not implemented: 4
- Total: 45

## Authentication and Access Control

### REQ-01 - SSO-only authentication via MUSE, no local passwords
- Code: config/initializers/epicas.rb, app/controllers/application_controller.rb,
app/models/user.rb
- Tests: spec/features/login_logout_spec.rb
- Status: Partial

### REQ-02 - All pages require login, unauthenticated redirected, no-role users see limited view
- Code: app/controllers/application_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb (unauthenticated user, no-role user)
- Status: Covered

### REQ-03 - Role-based access control, role changes logged
- Code: app/models/ability.rb, app/models/concerns/t05_permissions.rb, app/models/concerns/log_changes.rb, app/models/concerns/trackable_history.rb
- Tests: spec/models/ability_spec.rb, spec/models/concerns/t05_permissions_spec.rb,
spec/models/concerns/log_changes_spec.rb, spec/models/concerns/trackable_history_spec.rb
- Status: Covered

## Team (CCA) Management

### REQ-04 - Admin staff add/remove students from CCAs, date joined tracked
- Code: app/models/academic_access.rb, app/models/cca.rb, app/controllers/ccas_controller.rb
- Tests: spec/models/academic_access_spec.rb, spec/models/cca_spec.rb, spec/requests/
ccas_spec.rb
- Status: Covered

### REQ-05 - MEE staff export member lists
- Code: app/views/ccas/overview.xlsx.axlsx, app/controllers/ccas_controller.rb#overview
- Tests: spec/features/data_export_spec.rb
- Status: Covered

### REQ-06 - Admin assigns role titles, only Finance Officer unlocks budget
- Code: app/models/team_role.rb, app/models/ability.rb
- Tests: spec/models/team_role_spec.rb, spec/models/ability_spec.rb (student finance officer)
- Status: Covered

### REQ-07 - Students, leads, MEE staff see appropriate team info
- Code: app/controllers/ccas_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb (student, academic lead, safety team, finance team),
spec/requests/ccas_spec.rb
- Status: Covered

### REQ-08 - CCA team info page shows description, members, RA link, external links
- Code: app/views/ccas/show.html.haml, app/models/cca.rb
- Tests: spec/models/cca_spec.rb, spec/requests/ccas_spec.rb
- Status: Covered

## Purchase Requests

### REQ-09 - Finance-trained students submit purchase requests
- Code: app/controllers/purchases_controller.rb#create, app/models/purchase.rb, app/models/assigned_training.rb
- Tests: spec/requests/purchases_spec.rb, spec/models/purchase_spec.rb, spec/models/assigned_training_spec.rb
- Status: Covered

### REQ-10 - Trusted supplier CSV import, searchable autocomplete, re-upload updates
- Code: app/controllers/suppliers_controller.rb, app/models/supplier.rb, app/helpers/
csv_helper.rb
- Tests: spec/features/csv_upload_spec.rb, spec/models/supplier_spec.rb, spec/helpers/
csv_helper_spec.rb
- Status: Covered

### REQ-11 - Students view own requests with filter by status
- Code: app/controllers/purchases_controller.rb#pending, app/views/purchases/pending.html.haml
- Tests: spec/requests/purchases_spec.rb
- Status: Covered

### REQ-12 - Students view CCA requests, filterable/sortable/searchable
- Code: app/controllers/purchases_controller.rb#purchases
- Tests: spec/requests/ccas_spec.rb
- Status: Covered

### REQ-13 - Global CCA purchases view, limited fields, filterable
- Code: app/controllers/item_controller.rb#index, app/views/items/index.html.haml
- Tests: spec/requests/items_spec.rb
- Status: Covered

### REQ-14 - Workflow Requestor -> Safety -> Finance -> Ordered, sequential
- Code: app/models/purchase.rb, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb,
spec/models/approval_step_spec.rb
- Status: Covered

### REQ-15 - Approvers see pending list sorted oldest-first
- Code: app/controllers/purchases_controller.rb#pending, app/views/purchases/pending.html.haml
- Tests: spec/requests/approval_workflow_spec.rb, spec/requests/purchases_spec.rb
- Status: Covered

### REQ-16 - Authorised staff see full request list, filterable
- Code: app/controllers/ccas_controller.rb#purchases
- Tests: spec/requests/ccas_spec.rb
- Status: Covered

### REQ-17 - Actions: approve, decline, request more info, send back, all logged
- Code: app/controllers/purchases_controller.rb, app/models/approval_step.rb
- Tests: spec/requests/approval_workflow_spec.rb (all 5 actions), spec/models/purchase_transition_spec.rb
- Status: Covered

### REQ-18 - More info and revisions return to same stage, shown as comments
- Code: app/models/purchase.rb#request_more_info!, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb (request more info), spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-19 - Declined requests permanently closed, reason stored
- Code: app/models/purchase.rb#decline!, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb (decline), spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-20 - Students edit requests before Ordered, edits shown to reviewer and logged
- Code: app/controllers/purchases_controller.rb#update, app/models/item_log.rb, app/models/purchase_log.rb, app/models/concerns/log_changes.rb
- Tests: spec/requests/purchase_edit_spec.rb, spec/models/item_log_spec.rb, spec/models/purchase_log_spec.rb
- Status: Covered

### REQ-21 - Students withdraw requests before Ordered, reason required, approvers not notified
- Code: app/models/purchase.rb#withdraw!
- Tests: spec/models/purchase_transition_spec.rb (withdraw), spec/requests/approval_workflow_spec.rb,
spec/models/ability_spec.rb (student withdraw permission)
- Status: Covered

### REQ-22 - Elevated roles take over another student's request, logged, original notified
- Code: app/models/ability.rb 
- Tests: spec/models/ability_spec.rb
- Status: Not implemented

### REQ-23 - Approvers escalate via summary email to coordinator
- Code: app/controllers/purchases_controller.rb
- Tests: none
- Status: Not implemented

### REQ-24 - CCA Technician marks purchase as Ordered, notifies requestor, closes request
- Code: app/models/purchase.rb#mark_ordered!, app/controllers
/purchases_controller.rb#mark_ordered
- Tests: spec/models/purchase_trainsition_spec.rb#mark_ordered, spec/requests/approval_workflow_spec.rb (mark_ordered), spec/models/ability_spec.rb (CCA technician ordering actions)
- Status: Covered

### REQ-25 - CCA Technician marks as Unable to Order, sends back to requestor
- Code: app/models/purchase.rb#mark_unable_to_order!
- Tests: spec/models/purchase_transition_spec.rb#mark_unable_to_order!, spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-26 - Pre-approval verification checks (supplier, budget, RA, technical file)
- Code: app/controllers/purchases_controller.rb#create, app/models/purchase.rb validations
- Tests: spec/requests/purchases_spec.rb (supplier, budget, RA, tech file validations)
- Status: Covered

### REQ-27 - Budget availability check warns finance but does not block
- Code: app/controllers/purchases_controller.rb#approve, app/models/budget.rb
- Tests: spec/requests/approval_workflow_spec.rb
- Status: Covered

## Budget Management

### REQ-28 - Budget codes uploaded by finance, cost centre default, X accounts supported
- Code: app/models/budget.rb, app/enums/budget_type.rb, app/controllers/budgets_controller.rb
- Tests: spec/models/budget_spec.rb, spec/enums/budget_type_spec.rb, spec/decorators/budget_decorator_spec.rb, spec/requests/budgets_spec.rb
- Status: Covered

### REQ-29 - Real-time budget figures (total, committed, pending, spent, remaining), SAP sync
- Code: app/models/budget.rb, app/models/budget_datum.rb, app/decorators/budget_decorator.rb
- Tests: spec/models/budget_spec.rb, spec/models/budget_datum_spec.rb, spec/decorators/
budget_decorator_spec.rb
- Status: Covered

### REQ-30 - Budget visibility tied to role
- Code: app/models/ability.rb
- Tests: spec/models/ability_spec.rb (student finance officer, academic lead, finance team, global manager)
- Status: Covered

### REQ-31 - VAT fixed at 20%, incl/excl per item, post-order import duty adjustable
- Code: app/models/item.rb, app/models/purchase.rb
- Tests: spec/models/item_spec.rb (VAT calculations)
- Status: Partial

## Training

### REQ-32 - Staff record training, Finance mandatory, Safety informational
- Code: app/models/assigned_training.rb, app/models/training_module.rb
- Tests: spec/models/assigned_training_spec.rb, spec/models/training_module_spec.rb
- Status: Covered

### REQ-33 - Safety team records safety, admin records finance, records include type/date/recorder
- Code: app/models/ability.rb, app/controllers/assigned_trainings_controller.rb
- Tests: spec/models/ability_spec.rb (safety team, system administrator), spec/models/assigned_training_spec.rb, spec/requests/assigned_trainings_spec.rb
- Status: Covered

### REQ-34 - Training types managed centrally, sysadmin creates new types
- Code: app/controllers/training_modules_controller.rb, app/models/training_module.rb
- Tests: spec/models/training_module_spec.rb, spec/models/ability_spec.rb (system administrator), spec/requests/training_modules_spec.rb
- Status: Covered

## Notifications

### REQ-35 - In-site notifications for key events, unread count icon
- Code: app/models/notification.rb, app/models/user_notification.rb
- Tests: spec/models/notification_spec.rb, spec/models/user_notification_spec.rb
- Status: Partial

### REQ-36 - Urgency levels High/Medium/Low, sorted by urgency then date
- Code: app/models/notification.rb, app/enums/priority.rb
- Tests: none
- Status: Not tested

### REQ-37 - Email notifications with per-user preferences (stretch goal)
- Code: not implemented
- Tests: none
- Status: Not implemented

## Dashboards and Reporting

### REQ-38 - Student dashboard: requests, members, training, quick submit, notifications
- Code: app/controllers/dashboard_controller.rb#academic, app/views/dashboard/
academic.html.haml
- Tests: spec/requests/dashboards_spec.rb
- Status: Covered

### REQ-39 - Analytics dashboard for MEE staff, filterable, exportable
- Code: app/views/items/index.xlsx.axlsx, app/views/suppliers/index.xlsx.axlsx,
app/views/ccas/overview.xlsx.axlsx
- Tests: spec/features/data_export_spec.rb
- Status: Partial

### REQ-40 - Global manager summary report, exportable
- Code: not implemented
- Tests: none
- Status: Not implemented

## Audit Trail

### REQ-41 - Complete audit trail per request, non-deletable, searchable
- Code: app/conrtollers/audit_trail_controller.rb, app/views/audit_trail/index.html.haml, 
app/models/concerns/log_changes.rb, app/models/purchase_log.rb, app/models/item_log.rb,
app/models/supplier_log.rb, app/models/approval_step.rb
- Tests: spec/requests/audit_trail_spec.rb, spec/models/concerns/log_changes_spec.rb, spec/models/purchase_log_spec.rb,
spec/models/item_log_spec.rb, spec/models/supplier_log_spec.rb, spec/models/approval_step_spec.rb,
spec/models/purchase_transition_spec.rb (audit trail of all steps)
- Status: Covered

## Non-Functional Requirements

### REQ-42 - Responsive and mobile-friendly
- Code: app/packs/styles/*.scss, Bootstrap 5.3
- Tests: spec/features/responsive_layout_spec.rb
- Status: Covered

### REQ-43 - BCS Code of Conduct, professional standards
- Code: team-wide practice, code review process
- Tests: not applicable
- Status: Not tested

### REQ-44 - All data behind authentication
- Code: app/controllers/application_controller.rb
- Tests: spec/models/ability_spec.rb (unauthenticated user)
- Status: Covered

### REQ-45 - Searchable fields return minimal-latency results
- Code: pg_trgm GIN indexes on purchases.brief_description, items.description,
items.product_code, suppliers.supplier_name (db/schema.rb)
- Tests: none (performance)
- Status: Partial

## Gaps to close before final submission

Priority list for raising coverage, ordered by mark-scheme impact.

1. REQ-22 (takeover) and REQ-23 (escalation)
2. REQ-31
3. REQ-35/REQ-36
4. REQ-39
5. REQ-40
6. REQ-45

## Out of scope (for this sprint)

- REQ-05 (export member lists) deferred to post-submission polish.
- REQ-23 (escalation email), REQ-37 (email preferences),
REQ-39 (analytics), REQ-40 (global manager report) are explicitly marked as 
stretch or cut in the roadmap.

## Maintenance

Update this file whenever a new spec file is added or a requirement moves between statuses.
Keep the coverage summary counts in sync with the per-REQ entries.