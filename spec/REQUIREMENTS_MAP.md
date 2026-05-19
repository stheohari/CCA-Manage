# Requirements Traceability Map

Maps each functional and non-functional requirement to the code that
implements it and the RSpec files that exercise it.

Baseline: signed Requirements Specification v3 (26/03/2026). Entries
suffixed A/B (REQ-04B, 09A, 15A, 27A) are client-agreed additions made
after the v3 signing (priority weighting, cumulative budget warning,
custom categories, bulk CCA import). The one-CCA-per-student wording in
v3 was relaxed by the client; the system allows multiple memberships.

## How to read this document

Each entry lists the REQ ID, a short paraphrase, the primary code files,
the spec files that assert the behaviour, and a status label.

Status labels:

- Covered: one or more tests directly assert the requirement.
- Partial: implemented and partly tested, or the feature lives on an
  unmerged branch.
- Not implemented: deliberately cut or a stretch goal.
- Not applicable: process/professional requirement, no automated test.

## Coverage summary

Suite at time of writing: 1268 examples, 0 failures, 84% line coverage.

- Covered: 43
- Partial: 4
- Not implemented: 1
- Not applicable: 1
- Total: 49 (45 v3 requirements + 4 client-agreed additions)

## Authentication and Access Control

### REQ-01 - SSO-only authentication via MUSE, no local passwords
- Code: app/models/user.rb (EpiCas::DeviseHelper, active_for_authentication?), config/initializers/first_user_setup.rb
- Tests: spec/features/login_logout_spec.rb, spec/models/user_spec.rb
- Status: Covered

### REQ-02 - All pages require login, unauthenticated redirected, no-role users see limited view
- Code: app/controllers/application_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb (unauthenticated user, no-role user)
- Status: Covered

### REQ-03 - Role-based access control, role changes logged
- Code: app/models/ability.rb, app/models/concerns/t05_permissions.rb, app/models/concerns/log_changes.rb, app/models/concerns/trackable_history.rb
- Tests: spec/models/ability_spec.rb, spec/models/concerns/t05_permissions_spec.rb, spec/models/concerns/log_changes_spec.rb, spec/models/concerns/trackable_history_spec.rb
- Status: Covered

## Team (CCA) Management

### REQ-04 - Admin staff add/remove students from CCAs, date joined tracked
- Code: app/models/academic_access.rb, app/models/cca.rb, app/controllers/ccas_controller.rb
- Tests: spec/models/academic_access_spec.rb, spec/models/cca_spec.rb, spec/requests/ccas_spec.rb
- Status: Covered

### REQ-04B - Bulk CCA / member import from a defined file format
- Code: app/helpers/cca_import_helper.rb, app/controllers/ccas_controller.rb#import_ccas
- Tests: spec/helpers/cca_import_helper_spec.rb, spec/features/csv_upload_spec.rb
- Status: Partial (import parsing tested; full multi-file UI flow limited)

### REQ-05 - MEE staff export member lists
- Code: app/views/ccas/show.xlsx.axlsx, app/controllers/ccas_controller.rb (xlsx format)
- Tests: spec/features/data_export_spec.rb, spec/requests/cca_export_spec.rb
- Status: Covered

### REQ-06 - Admin assigns role titles, only Finance Officer unlocks budget
- Code: app/models/team_role.rb, app/models/ability.rb, app/controllers/team_roles_controller.rb
- Tests: spec/models/team_role_spec.rb, spec/models/ability_spec.rb, spec/requests/team_roles_spec.rb
- Status: Covered

### REQ-07 - Students, leads, MEE staff see appropriate team info
- Code: app/controllers/ccas_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb, spec/requests/ccas_spec.rb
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

### REQ-09A - Custom item categories alongside predefined categories
- Code: app/models/item_category.rb, app/controllers/purchases_controller.rb
- Tests: spec/models/item_category_spec.rb, spec/requests/purchases_spec.rb (custom categories)
- Status: Covered

### REQ-10 - Trusted supplier CSV import, searchable autocomplete, re-upload updates
- Code: app/controllers/suppliers_controller.rb, app/models/supplier.rb, app/helpers/csv_helper.rb
- Tests: spec/features/csv_upload_spec.rb, spec/models/supplier_spec.rb, spec/helpers/csv_helper_spec.rb
- Status: Covered

### REQ-11 - Students view own requests with filter by status
- Code: app/controllers/purchases_controller.rb#pending
- Tests: spec/requests/purchases_spec.rb
- Status: Covered

### REQ-12 - Students view CCA requests, filterable/sortable/searchable
- Code: app/controllers/ccas_controller.rb#purchases
- Tests: spec/requests/ccas_spec.rb
- Status: Covered

### REQ-13 - Global CCA purchases view, limited fields, filterable
- Code: app/controllers/items_controller.rb#index, app/views/items/index.html.haml
- Tests: spec/requests/items_spec.rb
- Status: Covered

### REQ-14 - Workflow Requestor -> Safety -> Finance -> Ordered, sequential
- Code: app/models/purchase.rb, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb, spec/models/approval_step_spec.rb
- Status: Covered

### REQ-15 - Approvers see pending list sorted oldest-first
- Code: app/controllers/purchases_controller.rb#pending
- Tests: spec/requests/approval_workflow_spec.rb, spec/requests/purchases_spec.rb
- Status: Covered

### REQ-15A - Project Lead sets a request's priority weighting (1-10), CCA-scoped
- Code: app/models/purchase.rb, app/controllers/purchases_controller.rb#prioritise, app/models/ability.rb
- Tests: spec/models/purchase_priority_weighting_spec.rb, spec/requests/purchase_prioritise_spec.rb
- Status: Covered

### REQ-16 - Authorised staff see full request list, filterable
- Code: app/controllers/ccas_controller.rb#purchases
- Tests: spec/requests/ccas_spec.rb
- Status: Covered

### REQ-17 - Actions: approve, decline, request more info, send back, all logged
- Code: app/controllers/purchases_controller.rb, app/models/approval_step.rb
- Tests: spec/requests/approval_workflow_spec.rb (all actions), spec/models/purchase_transition_spec.rb
- Status: Covered

### REQ-18 - More info and revisions return to same stage, shown as comments
- Code: app/models/purchase.rb, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-19 - Declined requests permanently closed, reason stored
- Code: app/models/purchase.rb, app/models/approval_step.rb
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-20 - Students edit requests before Ordered, edits shown to reviewer and logged
- Code: app/controllers/purchases_controller.rb#update, app/models/item_log.rb, app/models/purchase_log.rb, app/models/concerns/log_changes.rb
- Tests: spec/requests/purchase_edit_spec.rb, spec/models/item_log_spec.rb, spec/models/purchase_log_spec.rb
- Status: Covered

### REQ-21 - Students withdraw before Ordered, reason required, approvers not notified
- Code: app/models/purchase.rb#withdraw!
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb, spec/models/ability_spec.rb
- Status: Covered

### REQ-22 - Elevated roles take over another student's request, logged, original notified
- Code: app/models/purchase.rb#takeover!, app/controllers/purchases_controller.rb#takeover, app/models/ability.rb
- Tests: spec/models/purchase_takeover_spec.rb, spec/requests/purchase_takeover_spec.rb, spec/features/purchase_takeover_spec.rb
- Status: Covered

### REQ-23 - Approvers escalate via summary email to academic leads
- Code: app/models/purchase.rb#escalate!, app/controllers/purchases_controller.rb#escalate, app/mailers/escalation_mailer.rb
- Tests: spec/models/purchase_escalation_spec.rb, spec/requests/purchase_escalation_spec.rb, spec/mailers/escalation_mailer_spec.rb
- Status: Covered

### REQ-24 - CCA Technician marks purchase as Ordered, notifies requestor, closes request
- Code: app/models/purchase.rb#mark_ordered!, app/controllers/purchases_controller.rb#mark_ordered
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb, spec/models/ability_spec.rb
- Status: Covered

### REQ-25 - CCA Technician marks as Unable to Order, sends back to finance review
- Code: app/models/purchase.rb#mark_unable_to_order!
- Tests: spec/models/purchase_transition_spec.rb, spec/requests/approval_workflow_spec.rb
- Status: Covered

### REQ-26 - Pre-approval verification checks (supplier, budget, RA, technical file)
- Code: app/controllers/purchases_controller.rb#create, app/models/purchase.rb validations
- Tests: spec/requests/purchases_spec.rb
- Status: Covered

### REQ-27 - Budget availability check warns finance but does not block
- Code: app/controllers/purchases_controller.rb, app/models/budget.rb, app/services/budget_figures.rb
- Tests: spec/requests/purchases_spec.rb (budget overspend warnings), spec/models/budget_spec.rb
- Status: Covered

### REQ-27A - Cumulative warning when other pending requests would not fit
- Code: app/services/budget_figures.rb (other_pending_requests), app/controllers/purchases_controller.rb
- Tests: spec/models/budget_spec.rb (other_pending_requests), spec/requests/purchases_spec.rb (T-36/T-73 warnings)
- Status: Covered

## Budget Management

### REQ-28 - Budget codes uploaded by finance, cost centre default, X accounts supported
- Code: app/models/budget.rb, app/enums/budget_type.rb, app/controllers/budgets_controller.rb
- Tests: spec/models/budget_spec.rb, spec/enums/budget_type_spec.rb, spec/decorators/budget_decorator_spec.rb, spec/requests/budgets_spec.rb
- Status: Covered

### REQ-29 - Budget figures: total, committed, pending, spent, remaining (monthly value import)
- Code: app/models/budget.rb, app/models/budget_datum.rb, app/services/budget_figures.rb, app/decorators/budget_decorator.rb
- Tests: spec/models/budget_spec.rb, spec/models/budget_datum_spec.rb, spec/decorators/budget_decorator_spec.rb, spec/requests/budgets_spec.rb
- Status: Covered

### REQ-30 - Budget visibility tied to role
- Code: app/models/ability.rb
- Tests: spec/models/ability_spec.rb
- Status: Covered

### REQ-31 - VAT fixed at 20%, incl/excl per item
- Code: app/models/item.rb, app/models/purchase.rb
- Tests: spec/models/item_spec.rb (VAT calculations)
- Status: Covered (post-order import-duty adjustment explicitly descoped by the client)

## Training

### REQ-32 - Staff record training, Finance mandatory, Safety informational
- Code: app/models/assigned_training.rb, app/models/training_module.rb
- Tests: spec/models/assigned_training_spec.rb, spec/models/training_module_spec.rb
- Status: Covered

### REQ-33 - Safety records safety, admin records finance, records include type/date/recorder
- Code: app/models/ability.rb, app/controllers/assigned_trainings_controller.rb
- Tests: spec/models/ability_spec.rb, spec/models/assigned_training_spec.rb, spec/requests/assigned_trainings_spec.rb
- Status: Covered

### REQ-34 - Training types managed centrally, sysadmin creates new types
- Code: app/controllers/training_modules_controller.rb, app/models/training_module.rb
- Tests: spec/models/training_module_spec.rb, spec/models/ability_spec.rb, spec/requests/training_modules_spec.rb
- Status: Covered

## Notifications

### REQ-35 - In-site notifications for key events, unread count icon
- Code: app/models/notification.rb, app/models/user_notification.rb, app/services/notification_service.rb
- Tests: spec/models/notification_spec.rb, spec/models/user_notification_spec.rb, spec/requests/user_notifications_spec.rb, spec/services/notification_service_spec.rb
- Status: Covered

### REQ-36 - Urgency levels High/Medium/Low, sorted by urgency then date
- Code: app/models/notification.rb, app/controllers/user_notifications_controller.rb
- Tests: spec/models/notification_spec.rb, spec/enums/enums_spec.rb
- Status: Partial (priority tiers tested; explicit sort-order assertion light)

### REQ-37 - Email notifications with per-user preferences (stretch goal)
- Code: not implemented
- Tests: none
- Status: Not implemented (cut stretch goal)

## Dashboards and Reporting

### REQ-38 - Student dashboard: requests, members, training, quick submit, notifications
- Code: app/controllers/dashboard_controller.rb#academic
- Tests: spec/requests/dashboards_spec.rb
- Status: Covered

### REQ-39 - Analytics dashboard for MEE staff, filterable, exportable
- Code: app/controllers/dashboard_controller.rb#staff, app/views/items/index.xlsx.axlsx, app/views/suppliers/index.xlsx.axlsx
- Tests: spec/features/staff_dashboard_spec.rb, spec/requests/staff_dashboard_spec.rb, spec/features/data_export_spec.rb
- Status: Covered

### REQ-40 - Global manager summary report, exportable
- Code: app/controllers/dashboard_controller.rb#global_manager, app/views/dashboard/global_manager.xlsx.axlsx
- Tests: spec/requests/dashboards_spec.rb, spec/features/data_export_spec.rb
- Status: Covered

## Audit Trail

### REQ-41 - Complete audit trail per request, non-deletable, searchable
- Code (on main): app/models/concerns/log_changes.rb, app/models/purchase_log.rb, app/models/item_log.rb, app/models/supplier_log.rb, app/models/approval_step.rb
- Code (dedicated searchable page): app/controllers/audit_trail_controller.rb, app/models/audit_log.rb - on the audit-page branch, not yet merged
- Tests: spec/models/concerns/log_changes_spec.rb, spec/models/purchase_log_spec.rb, spec/models/item_log_spec.rb, spec/models/supplier_log_spec.rb, spec/models/approval_step_spec.rb, spec/models/purchase_transition_spec.rb
- Status: Partial (per-record change history covered and tested; the cross-purchase searchable audit page is on the audit-page branch, pending merge and its own specs)

## Non-Functional Requirements

### REQ-42 - Responsive and mobile-friendly
- Code: app/packs/styles/*.scss, Bootstrap 5.3
- Tests: spec/features/responsive_layout_spec.rb
- Status: Covered

### REQ-43 - BCS Code of Conduct, professional standards
- Code: team-wide practice, code review process
- Tests: not applicable
- Status: Not applicable

### REQ-44 - All data behind authentication
- Code: app/controllers/application_controller.rb
- Tests: spec/models/ability_spec.rb (unauthenticated user), spec/features/purchase_access_control_spec.rb
- Status: Covered

### REQ-45 - Searchable fields return minimal-latency results
- Code: pg_trgm GIN indexes on purchases.brief_description, items.description, items.product_code, suppliers.supplier_name (db/schema.rb)
- Tests: search behaviour covered by spec/requests/ccas_spec.rb and spec/requests/suppliers_spec.rb; raw latency not load-tested
- Status: Partial (functional search tested; performance not benchmarked, load testing out of scope)

## Remaining gaps before final submission

1. REQ-41 - the dedicated searchable audit-trail page is on the
   audit-page branch; needs its bugs fixed (empty-table guard,
   date-filter), specs, and merge. Owned by Conrad.
2. REQ-36 - add an explicit assertion for urgency-then-date ordering.
3. REQ-04B - add a feature spec for the full multi-file CCA import flow.

## Out of scope (agreed)

- REQ-37 (per-user email preferences) - stretch goal, cut.
- Post-order import-duty adjustment within REQ-31 - the client
  explicitly asked for this to be excluded.
- REQ-45 load/performance testing - disproportionate to the user base;
  functional search is covered, raw latency is not benchmarked.

## Maintenance

Update this file whenever a spec is added or a requirement changes
status. Keep the coverage summary in sync with the per-REQ entries, and
only cite spec files that actually exist (the previous version cited
several that did not - do not reintroduce that).