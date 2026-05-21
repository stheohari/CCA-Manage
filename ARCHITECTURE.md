# Architecture Overview

## System Purpose
CCAmanage is a purchase request management system for the Faculty of Engineering at the University of Sheffield. It replaces a manual Google Docs/Spreadsheets workflow with a structured web application.

## Tech Stack
- Ruby on Rails 8.0.x / Ruby 3.4.5
- PostgreSQL 16
- Shakapacker 9.5.0 (webpack for frontend assets)
- Bootstrap 5.3.3 + Bootstrap Icons
- epiCAS SSO (university MUSE authentication)
- HAML templating
- Devise (authentication framework) + CanCanCan (authorisation)
- Hotwire / Turbo (progressive enhancement)
- Pagy (pagination), Ransack (filter / sort / search)
- Draper (view decorators), simple_form (form helpers)
- Prawn (PDF export), caxlsx (XLSX export)
- delayed_job (background jobs)
- Sentry (error tracking)
- RSpec, FactoryBot, Capybara, axe-core (testing)

## Key Concepts

### Users and Roles
Users authenticate via university SSO. No passwords are stored.
There are two role mechanisms:
- **AcademicAccess** - links a user to a CCA with a team role (student, finance officer, etc.)
- **StaffAccess** - grants MEE staff permissions (safety team, finance team, admin, etc.)

Role-checking methods are in `app/models/concerns/t05_permissions.rb`.
Authorisation rules are in `app/models/ability.rb` (CanCanCan).

### Purchase Approval Workflow
The core of the system. A purchase request follows this flow:

```
Requested -> MEE Safety Review -> MEE Finance Review -> Order Approved -> Order Placed
```

Side paths: More Info Required, Declined (terminal), Withdrawn (terminal), Unable to Order.

State machine logic is in `app/models/purchase.rb` (submit!, transition_to!, withdraw!).
Controller actions are in `app/controllers/purchases_controller.rb`.

### Audit Trail
The system has two audit mechanisms.

Per-field change history is captured by the `LogChanges` concern and lands in
three table-specific log tables: `purchase_logs`, `item_logs`, `supplier_logs`.
Each row records what field changed, the old and new values, and who made the
change.

Workflow history sits on `approval_steps`, which records who reviewed each
request, when, what action they took, and any comment.

Cross record system-wide history lives in the `audit_logs` table, populated
by per-model callbacks. The searchable timeline at `/audit_trail` filters and
graphs these events, gated to staff roles via CanCanCan.

### Budget Management
Each CCA has budget codes (cost centres or X-accounts).
Budget history is tracked via `budget_data` table - each update creates a new record.
Budget figures: total, committed, pending, spent, remaining

### Supplier Management
Trusted suppliers are managed centrally and can be imported via CSV at
`/suppliers/upload`. Non-trusted suppliers are created during purchase
submission with a written justification. Supplier autocomplete is
served by the `suppliers#complete` action at `/suppliers/:search_string`.

## Database Schema
The database is built with Users as core entities, linked to CCAs and roles. 
Purchases are linked to CCAs, suppliers, and budget codes. 
Logs track changes to purchases, items, and suppliers. Budget data tracks historical budget figures for each CCA.
We spent a lot of time initially designing the database to support the creation of auditable data in various forms,
including the aforementioned logs as well as discarded_at and revoked_at indicators.
![Database schema for CCAmanage (users, CCAs, purchases, items, approval steps, budgets, audit logs)](Database_diagram.png)


## Directory Structure

```
app/
|-- controllers/    - Request handling, approval actions
|-- models/         - Business logic, state machine, validations
|   |-- ability.rb  - All authorisation rules (CanCanCan)
|   |-- concerns/   - Shared behaviours (Log Changes, T05Permissions)
|
|-- views/          - HAML templates
|-- enums/          - Value objects (Stage, ReviewerAction, Category, etc.)
|-- helpers/        - View helpers and CSV import logic
|-- decorators/     - Draper decorators for presentation
|-- packs/          - Frontend assets (JS, SCSS, images)

config/
|-- routes.rb       - All URL mappings
|-- deploy/         - Capistrano deployment configs

db/
|-- schema.rb       - Current database structure
|-- seeds.rb        - Development/demo seed data
|-- migrate/        - All migrations (chronological)

spec/
|-- models/         - Model unit tests
|   |-- concerns/   - Concern specs (LogChanges, T05Permissions, ItemLogChanges)
|-- requests/       - Controller integration tests
|-- features/       - Browser-based feature tests (Capybara) + axe-core accessibility
|-- helpers/        - Helper method tests
|-- services/       - Service object tests
|-- mailers/        - Mailer tests
|-- decorators/     - Decorator tests
|-- jobs/           - Background job tests
|-- enums/          - Enum value tests
|-- factories/      - FactoryBot test data definitions
```

## Common Tasks

### Running Locally
```bash
bundle exec rails s       # Terminal 1: Rails server
bin/shakapacker           # Terminal 2: Webpack dev server
```

### Running Tests
```bash
bundle exec rspec                                  # full suite
bundle exec rspec path/to/spec.rb                  # single file, eg bundle exec rspec spec/models/purchase_spec.rb
bundle exec rspec path/to/spec.rb:42               # single example at a given line, eg bundle exec rspec spec/models/purchase_spec.rb:42
```

### Seeding Data
```bash
bundle exec rails db:seed
```

### Importing Suppliers
Upload a CSV at `/suppliers/upload` with columns:
    supplier name, supplier_code, trusted.

### Continuous Integration

The GitLab pipeline (`.gitlab-ci.yml`) runs four blocking stages on every push:

- `rspec` — full RSpec suite (1,340 examples, ~87% line coverage at submission)
- `bundler-audit` — Ruby gem CVE check
- `yarn-audit` — JS dependency CVE check
- `brakeman` — Rails static analysis (artefact uploaded as HTML report)

A red build blocks merges into main.

## Environment Variables
- SSO: configured via the epi_cas gem, wired in config/application.rb and config/routes.rb. No local passwords stored.
- SMTP: configured for the Sheffield University mailhost in config/application.rb. The dev environment uses letter_opener instead.
- Sentry: error tracking enabled in non-development environments via config/initializers/sentry.rb.
- Logging: sensitive parameters (passw, email, secret, token, _key, crypt, salt, certificate, otp, ssn, cvv, cvc) are scrubbed at the Rails logger level by config/initializers/filter_parameter_logging.rb.
- Production SSL: config/environments/production.rb sets `assume_ssl` and `force_ssl` to true.