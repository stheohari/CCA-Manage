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

- Covered: 21
- Partial: 11
- Not tested: 6
- Not implemented: 7
- Total: 45

## Authentication and Access Control

### REQ-01 - SSO-only quthentication via MUSE, no local passwords
- Code: config/initializers/epicas.rb, app/controllers/application_controller.rb
- TestsL spec/features/login_logout_spec.rb
- Status: Partial

### REQ-02 - All pages require login, unauthenticated redirected, no-role users see limited view
- Code: app/controllers/application_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb (unauthenticated user, no-role user)
- Status: Covered

### REQ-03 - Role-based access control, role changes logged
- Code: app/models/ability.rb, app/models/concerns/t05_permissions.rb, app/models/concerns/log_changes.rb
- Test: spec/models/ability_spec.rb, spec/models/concerns/t05_permissions_spec.rb,
spec/models/concerns/log_changes_spec.rb
- Status: Covered

## Team (CCA) Management

### REQ-04 - Admin staff add/remove students from CCAs, date joined tracked
- Code: app/models/academic_access.rbm app/models/cca.rb
- Tests: spec/models/academic_access_spec.rb, spec/models/cca_spec.rb
- Status: Partial

### REQ-05 - MEE staff export member lists
- Code: app/controllers/ccas_controller.rb (export action planned)
- Tests: none
- Status: Not implemented

### REQ-06 - Admin assigns role titles, only Finance Officer unlocks budget
- Code: app/models/team_role.rb, app/models/ability.rb
- Tests: spec/models/team_role_spec.rb, spec/models/ability_spec.rb (student finance officer)
- Status: Covered

### REQ-07 - Students, leads, MEE staff see appropriate team info
- Code: app/controllers/ccas_controller.rb, app/models/ability.rb
- Tests: spec/models/ability_spec.rb (student, academic lead, safety team, finance team)
- Status: Covered

### REQ-08 - CCA team info page shows description, members, RA link, external links
- Code: app/views/ccas/show.html.haml, app/models/cca.rb
- Tests: 