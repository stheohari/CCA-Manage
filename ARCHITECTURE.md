# Architecture Overview

## System Purpose
CCAmanage is a purchase request management system for the Faculty of Engineering at the University of Sheffield. It replaces a manual Google Docs/Spreadsheets workflow with a structured web application.

## Tech Stack
- Ruby on Rails 8.0.2 / Ruby 3.4.5
- PostgreSQL 16
- Shakapacker 9.5.0 (webpack for frontend assets)
- Bootstrap 5.3.3 + Bootstrap Icons
- epiCAS SSO (university MUSE authentication)
- HAML templating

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

State machine login is in `app/models/purchase.rb` (submit!, transition_to!, withdraw!).
Controller actions are in `app/controller/purchases_controller.rb`.

### Audit Trail
Every change is logged automatically via the `LogChanges` concern.
Three log tables: `purchase_logs`, `item_logs`, `supplier_logs`.
Approval steps also serve as an audit trail (who reviewed, when, what action, what comment).
A searchable cross-purchase audit trail page is at `/audit_trail`.

### Budget Management
Each CCA has budget codes (cost centres or X-accounts).
Budget history is tracked via `budget_data` table - each update creates a new record.
Budget figures: total, committed, pending, spent, remaining

### Supplier Management
~18,000 trusted suppliers imported via CSV from SAP.
Non-trusted suppliers created during purchase submission with justification.
Supplier autocomplete API at `/api/suppliers/:search_string`.

## Database Schema
The database is built with Users as core entities, linked to CCAs and roles. 
Purchases are linked to CCAs, suppliers, and budget codes. 
Logs track changes to purchases, items, and suppliers. Budget data tracks historical budget figures for each CCA.
We spent a lot of time initially designing the database to support the creation of auditable data in various forms,
including the aforementioned logs as well as discarded_at and revoked_at indicators.
![image](/DB_diagram.png)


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
|-- requests/       - Controller integration tests
|-- features/       - Browser-based feature tests (Capybara)
|-- helpers/        - Helper method tests
|-- enums/          - Enum value tests
|-- factories/      - FactoryBot test data definitions

## Common Tasks

### Running locally
```bash
bundle exec rails s       # Terminal 1: Rails server
bin/shakapacker           # Terminal 2: Webpack dev server
```

### Running tests
```bash
bundle exec rspec                                  # Full suite
bundle exec rspec spec/models/purchase_spec.rb     # single file

### Seeding data
```bash
bundle exec rails db:seed
```

### Importing suppliers
Upload a CSV at `/suppliers/upload` with columns:
    supplier name, supplier_code, trusted.

## Environment Variables
- SSO is configured via epiCAS gem
    (config/initializers/session_store.rb)
- SMTP configured for Sheffield University mailhost
- Sentry for error tracking in production