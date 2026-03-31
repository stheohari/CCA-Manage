# frozen_string_literal: true

# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: "Star Wars" }, { name: "Lord of the Rings" }])
#   Character.create(name: "Luke", movie: movies.first)

ItemLog.delete_all
UserNotification.delete_all
ItemCategory.delete_all
AssignedTraining.delete_all
AcademicAccess.delete_all
ApprovalStep.delete_all
StaffAccess.delete_all
Item.delete_all
PurchaseLog.delete_all
Purchase.delete_all
Budget.update_all(budget_data_id: nil)
BudgetDatum.delete_all
Budget.delete_all
Cca.delete_all
SupplierLog.delete_all
Supplier.delete_all
TrainingModule.delete_all
Notification.delete_all
TeamRole.delete_all
User.delete_all

# Users

alice = User.create!(
  username: 'Alice128', first_name: 'Alice', surname: 'Smith', email: 'alicesmith1@Sheffield.com',
  user_type: UserType::ACADEMIC
)
bob = User.create!(
  username: 'Bob123', first_name: 'Bob', surname: 'Johnson', email: 'bob@example.com',
  user_type: UserType::STAFF
)
charlie = User.create!(
  username: 'Charlie456', first_name: 'Charlie', surname: 'Brown', email: 'charlie@example.com',
  user_type: UserType::ACADEMIC
)
david = User.create!(
  username: 'David789', first_name: 'David', surname: 'Wilson', email: 'david@example.com',
  user_type: UserType::STAFF
)
eve = User.create!(
  username: 'Eve321', first_name: 'Eve', surname: 'Davis', email: 'eve@example.com',
  user_type: UserType::ACADEMIC
)
frank = User.create!(
  username: 'Frank654', first_name: 'Frank', surname: 'Miller', email: 'frank@example.com',
  user_type: UserType::STAFF
)
george = User.create!(
  username: 'George987', first_name: 'George', surname: 'Garcia', email: 'george@example.com',
  user_type: UserType::STAFF
)
harry = User.create!(
  username: 'Harry111', first_name: 'Harry', surname: 'Martinez', email: 'harry@example.com',
  user_type: UserType::STAFF
)
isobel = User.create!(
  username: 'Isobel222', first_name: 'Isobel', surname: 'Philpott', email: 'isobel@example.com',
  user_type: UserType::STAFF
)
jacob = User.create!(
  username: 'Jacob333', first_name: 'Jacob', surname: 'Anderson', email: 'jacob@example.com',
  user_type: UserType::ACADEMIC
)
kate = User.create!(
  username: 'Kate444', first_name: 'Kate', surname: 'Thomas', email: 'kate@example.com',
  user_type: UserType::ACADEMIC
)
lisa = User.create!(
  username: 'Lisa555', first_name: 'Lisa', surname: 'Taylor', email: 'lisa@example.com',
  user_type: UserType::ACADEMIC
)
michael = User.create!(
  username: 'Michael666', first_name: 'Michael', surname: 'Moore', email: 'michael@example.com',
  user_type: UserType::ACADEMIC
)
nancy = User.create!(
  username: 'Nancy777', first_name: 'Nancy', surname: 'Jackson', email: 'nancy@example.com',
  user_type: UserType::ACADEMIC
)
oscar = User.create!(
  username: 'Oscar888', first_name: 'Oscar', surname: 'White', email: 'oscar@example.com',
  user_type: UserType::ACADEMIC
)
paul = User.create!(
  username: 'Paul999', first_name: 'Paul', surname: 'Harris', email: 'paul@example.com',
  user_type: UserType::ACADEMIC
)
quincy = User.create!(
  username: 'Quincy000', first_name: 'Quincy', surname: 'Martin', email: 'quincy@example.com',
  user_type: UserType::ACADEMIC
)
rachel = User.create!(
  username: 'Rachel111', first_name: 'Rachel', surname: 'Thompson', email: 'rachel@example.com',
  user_type: UserType::ACADEMIC
)
User.create!(
  username: 'Steve222', first_name: 'Steve', surname: 'Garcia', email: 'steve@example.com',
  user_type: UserType::NONE
)
User.create!(
  username: 'aca24cr', first_name: 'Conrad', surname: 'Robinson',
  email: 'crobinson6@sheffield.ac.uk', user_type: UserType::ACADEMIC
)
saul = User.create!(
  username: 'ace23st', first_name: 'Saul', surname: 'Theohari', email: 'sigmaballs@eg.com',
  user_type: UserType::ACADEMIC
)
estella = User.create!(
  username: 'acb23ep', first_name: 'Estella', surname: 'Perkons',
  email: 'eperkons1@sheffield.ac.uk', user_type: UserType::ACADEMIC
)
anna = User.create!(
  username: 'acd24ap', first_name: 'Anna', surname: 'Pakhaliuk',
  email: 'apakhaliuk1@sheffield.ac.uk', user_type: UserType::ACADEMIC
)
# Owen
User.create!(
  username: 'acb23ob', first_name: 'Owen', surname: 'Brooks', email: 'obrooks1@sheffield.ac.uk',
  user_type: UserType::NONE
)

# CCAs
comp_sci = Cca.create!(
  title: 'Computer Science', description: 'Department of Computer Science',
  risk_assessment_url: 'http://example.com/risk_assessment_cs.pdf'
)
math = Cca.create!(
  title: 'Mathematics', description: 'Department of Mathematics',
  risk_assessment_url: 'http://example.com/risk_assessment_math.pdf'
)
physics = Cca.create!(
  title: 'Physics', description: 'Department of Physics',
  risk_assessment_url: 'http://example.com/risk_assessment_physics.pdf'
)

# Suppliers
tech_supplier = Supplier.create!(
  supplier_name: 'Tech Supplies Inc.', supplier_code: 'TS001', trusted: true
)
office_essentials = Supplier.create!(
  supplier_name: 'Office Essentials Ltd.', supplier_code: 'OE002', trusted: false
)
lab_equipment = Supplier.create!(
  supplier_name: 'Lab Equipment Co.', supplier_code: 'LE003', trusted: true
)

# TrainingModules

health_safety = TrainingModule.create!(
  title: 'Health and Safety',
  description: 'Mandatory health and safety training for all staff and students.'
)
finance = TrainingModule.create!(
  title: 'Finance',
  description: 'Training on data protection and privacy regulations.'
)

# Notifications

purchase_request_approved = Notification.create!(
  title: 'Purchase Request Approved', message: 'Your purchase request has been approved.'
)
purchase_request_rejected = Notification.create!(
  title: 'Purchase Request Rejected', message: 'Your purchase request has been rejected.'
)
budget_update = Notification.create!(
  title: 'Budget Update', message: 'Your budget has been updated.'
)

# TeamRoles
team_roles = [
  { role_name: RoleTypeAcademic::PROJECT_LEAD, role_type: RoleTypeAcademic::PROJECT_LEAD },
  { role_name: RoleTypeAcademic::STUDENT, role_type: RoleTypeAcademic::STUDENT },
  { role_name: RoleTypeAcademic::FINANCE_OFFICER, role_type: RoleTypeAcademic::FINANCE_OFFICER },
  { role_name: RoleTypeAcademic::ACADEMIC_LEAD, role_type: RoleTypeAcademic::ACADEMIC_LEAD },
  { role_name: RoleTypeAcademic::CUSTOM, role_type: RoleTypeAcademic::CUSTOM },
  { role_name: RoleTypeAcademic::SAFETY_OFFICER, role_type: RoleTypeAcademic::SAFETY_OFFICER }
]

TeamRole.upsert_all(team_roles)

# UserNotifications

user_notifications_data = [
  { receiver_id: alice.id, notification_id: purchase_request_approved.id },
  { receiver_id: bob.id, notification_id: purchase_request_rejected.id },
  { receiver_id: charlie.id, notification_id: budget_update.id }
]

UserNotification.insert_all!(user_notifications_data)

# Budgets

comp_sci_budget = Budget.create!(cca: comp_sci, budget_type: BudgetType::X_ACCOUNT, cost_code: 'X001')
math_budget = Budget.create!(cca: math, budget_type: BudgetType::X_ACCOUNT, cost_code: 'X002')
physics_budget = Budget.create!(cca: physics, budget_type: BudgetType::COST_CENTRE, cost_code: 'C003')

# Budget Data

budget_data = [
  { budget_id: comp_sci_budget.id, value: 2990.0 },
  { budget_id: math_budget.id, value: 1020.0 },
  { budget_id: physics_budget.id, value: 1000.0 }
]
BudgetDatum.insert_all!(budget_data)

# StaffAccess
staff_access_data = [
  { user_id: bob.id, role: RoleMee::FINANCE_TEAM, assigned_by_id: david.id },
  { user_id: david.id, role: RoleMee::ADMIN_TEAM, assigned_by_id: david.id },
  { user_id: frank.id, role: RoleMee::SAFETY_TEAM, assigned_by_id: david.id },
  { user_id: george.id, role: RoleMee::FINANCE_COORDINATOR, assigned_by_id: david.id },
  { user_id: harry.id, role: RoleMee::SAFETY_COORDINATOR, assigned_by_id: david.id },
  { user_id: isobel.id, role: RoleMee::READ_ONLY_REVIEWER, assigned_by_id: david.id }
]
StaffAccess.insert_all!(staff_access_data)

# Assigned Trainings

assigned_training = [
  { user_id: alice.id, training_id: health_safety.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: eve.id, training_id: finance.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: paul.id, training_id: health_safety.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: oscar.id, training_id: finance.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: quincy.id, training_id: health_safety.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: rachel.id, training_id: health_safety.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: estella.id, training_id: finance.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
]

AssignedTraining.insert_all!(assigned_training)

# Academic Access

academic_data = [
  { user_id: alice.id, cca_id: comp_sci.id, team_role_id: 1, assigned_by_id: david.id },
  { user_id: charlie.id, cca_id: comp_sci.id, team_role_id: 4, assigned_by_id: david.id },
  { user_id: oscar.id, cca_id: comp_sci.id, team_role_id: 3, assigned_by_id: david.id },
  { user_id: lisa.id, cca_id: comp_sci.id, team_role_id: 1, assigned_by_id: david.id },
  { user_id: paul.id, cca_id: math.id, team_role_id: 6, assigned_by_id: david.id },
  { user_id: nancy.id, cca_id: math.id, team_role_id: 4, assigned_by_id: david.id },
  { user_id: kate.id, cca_id: math.id, team_role_id: 1, assigned_by_id: david.id },
  { user_id: quincy.id, cca_id: math.id, team_role_id: 3, assigned_by_id: david.id },
  { user_id: jacob.id, cca_id: physics.id, team_role_id: 1, assigned_by_id: david.id },
  { user_id: michael.id, cca_id: physics.id, team_role_id: 4, assigned_by_id: david.id },
  { user_id: eve.id, cca_id: physics.id, team_role_id: 3, assigned_by_id: david.id },
  { user_id: rachel.id, cca_id: physics.id, team_role_id: 6, assigned_by_id: david.id },
  { user_id: saul.id, cca_id: comp_sci.id, team_role_id: 5, assigned_by_id: david.id },
  { user_id: anna.id, cca_id: comp_sci.id, team_role_id: 1, assigned_by_id: david.id },
  { user_id: estella.id, cca_id: comp_sci.id, team_role_id: 3, assigned_by_id: david.id }
]

AcademicAccess.insert_all!(academic_data)

# Purchases

engine_purchase = Purchase.create!(
  requestor_id: estella.id, cca: comp_sci, supplier: tech_supplier, budget: comp_sci_budget,
  brief_description: 'Engine for car', purpose: 'Make car go vroom'
)
coffee_purchase = Purchase.create!(
  requestor_id: quincy.id, cca: math, supplier: office_essentials, budget: math_budget,
  brief_description: 'Some Coffee for the team', purpose: 'Coffee makes us productive'
)
phone_purchase = Purchase.create!(
  requestor_id: eve.id, cca: physics, supplier: lab_equipment, budget: physics_budget,
  brief_description: 'Nuclear Reactor', purpose: 'Purely work purposes, promise'
)

[engine_purchase, coffee_purchase, phone_purchase].each do |purchase|
  ApprovalStep.create!(purchase: purchase, stage: Stage::REQUESTED)
  current_step = ApprovalStep.create!(purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW)
  purchase.update_columns(approval_step_id: current_step.id)
end

# Items
items_data = [
  { purchase_id: engine_purchase.id, description: 'Exhaust Manifold', product_code: '2308930',
    product_url: 'http://example.com/exhaust_manifold', quantity: 1, unit_cost: 800.00,
    vat_included: true },
  { purchase_id: engine_purchase.id, description: 'Battery', product_code: '2308931',
    product_url: 'http://example.com/battery', quantity: 1, unit_cost: 150.00, vat_included: true },
  { purchase_id: engine_purchase.id, description: 'Intake Valve', product_code: '2308932',
    product_url: 'http://example.com/intake_valve', quantity: 4, unit_cost: 50.00,
    vat_included: true },
  { purchase_id: coffee_purchase.id, description: 'Coffee', product_code: '2308933',
    product_url: 'http://example.com/coffee', quantity: 10, unit_cost: 10.00, vat_included: true },
  { purchase_id: phone_purchase.id, description: 'Phone', product_code: '2308934',
    product_url: 'http://example.com/phone', quantity: 1, unit_cost: 200.00, vat_included: true }
]

Item.insert_all!(items_data)

# Item Category

ex_man = Item.find_by(product_code: '2308930')
batt = Item.find_by(product_code: '2308931')
coff = Item.find_by(product_code: '2308933')
phn = Item.find_by(product_code: '2308934')
# Item Category

item_categories_data = [
  { item_id: ex_man.id, category: Category::MECHANICAL },
  { item_id: batt.id, category: Category::ELECTRICAL },
  { item_id: coff.id, category: Category::OTHER },
  { item_id: phn.id, category: Category::SYSTEM },
  { item_id: phn.id, category: Category::ELECTRICAL }
]

ItemCategory.insert_all!(item_categories_data)

pcb_purchase = Purchase.create!(
  requestor_id: estella.id, cca: comp_sci, supplier: tech_supplier, budget: comp_sci_budget,
  brief_description: 'PCB Boards', purpose: 'PCB board stuff'
)
ApprovalStep.create!(purchase: pcb_purchase, stage: Stage::REQUESTED)
pcb_current_step = ApprovalStep.create!(
  purchase: pcb_purchase, stage: Stage::MEE_SAFETY_REVIEW,
  reviewer: frank, reviewer_action: ReviewerAction::REQUEST_MORE_INFO, comment: 'Are you sure the item cost is correct?'
)
pcb_purchase.update_columns(approval_step_id: pcb_current_step.id)

pcb_item = Item.create!(
  purchase: pcb_purchase, description: 'PCB board', product_code: 'PCB001',
  product_url: 'http://example.com/pcb', quantity: 10, unit_cost: 10.00, vat_included: true
)
ItemCategory.insert_all!([ { item_id: pcb_item.id, category: Category::ELECTRICAL } ])

suppliers = []
path = 'engineering_suppliers.csv'
if File.exist?(path)
  File.open(path, 'r') do |f|
    f.each_line do |line|
      line_arr = line.split(',')
      suppliers.append({ supplier_name: line_arr[1], supplier_code: line_arr[0],
                         trusted: line_arr[2] })
    end
    Supplier.insert_all!(suppliers)
  end
end
