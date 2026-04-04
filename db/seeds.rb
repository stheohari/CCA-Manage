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
# Break the Purchase <-> ApprovalStep FK cycle before bulk deletes.
Purchase.unscoped.update_all(approval_step_id: nil)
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
  user_type: 'academic'
)
bob = User.create!(
  username: 'Bob123', first_name: 'Bob', surname: 'Johnson', email: 'bob@example.com',
  user_type: 'staff'
)
charlie = User.create!(
  username: 'Charlie456', first_name: 'Charlie', surname: 'Brown', email: 'charlie@example.com',
  user_type: 'academic'
)
david = User.create!(
  username: 'David789', first_name: 'David', surname: 'Wilson', email: 'david@example.com',
  user_type: 'staff'
)
eve = User.create!(
  username: 'Eve321', first_name: 'Eve', surname: 'Davis', email: 'eve@example.com',
  user_type: 'academic'
)
frank = User.create!(
  username: 'Frank654', first_name: 'Frank', surname: 'Miller', email: 'frank@example.com',
  user_type: 'staff'
)
george = User.create!(
  username: 'George987', first_name: 'George', surname: 'Garcia', email: 'george@example.com',
  user_type: 'staff'
)
harry = User.create!(
  username: 'Harry111', first_name: 'Harry', surname: 'Martinez', email: 'harry@example.com',
  user_type: 'staff'
)
isobel = User.create!(
  username: 'Isobel222', first_name: 'Isobel', surname: 'Philpott', email: 'isobel@example.com',
  user_type: 'staff'
)
jacob = User.create!(
  username: 'Jacob333', first_name: 'Jacob', surname: 'Anderson', email: 'jacob@example.com',
  user_type: 'academic'
)
kate = User.create!(
  username: 'Kate444', first_name: 'Kate', surname: 'Thomas', email: 'kate@example.com',
  user_type: 'academic'
)
lisa = User.create!(
  username: 'Lisa555', first_name: 'Lisa', surname: 'Taylor', email: 'lisa@example.com',
  user_type: 'academic'
)
michael = User.create!(
  username: 'Michael666', first_name: 'Michael', surname: 'Moore', email: 'michael@example.com',
  user_type: 'academic'
)
nancy = User.create!(
  username: 'Nancy777', first_name: 'Nancy', surname: 'Jackson', email: 'nancy@example.com',
  user_type: 'academic'
)
oscar = User.create!(
  username: 'Oscar888', first_name: 'Oscar', surname: 'White', email: 'oscar@example.com',
  user_type: 'academic'
)
paul = User.create!(
  username: 'Paul999', first_name: 'Paul', surname: 'Harris', email: 'paul@example.com',
  user_type: 'academic'
)
quincy = User.create!(
  username: 'Quincy000', first_name: 'Quincy', surname: 'Martin', email: 'quincy@example.com',
  user_type: 'academic'
)
rachel = User.create!(
  username: 'Rachel111', first_name: 'Rachel', surname: 'Thompson', email: 'rachel@example.com',
  user_type: 'academic'
)
User.create!(
  username: 'Steve222', first_name: 'Steve', surname: 'Garcia', email: 'steve@example.com',
  user_type: 'none'
)
User.create!(
  username: 'aca24cr', first_name: 'Conrad', surname: 'Robinson',
  email: 'crobinson6@sheffield.ac.uk', user_type: 'academic'
)
saul = User.create!(
  username: 'ace23st', first_name: 'Saul', surname: 'Theohari', email: 'sigmaballs@eg.com',
  user_type: 'academic'
)
User.create!(
  username: 'acb23ep', first_name: 'Estella', surname: 'Perkons',
  email: 'eperkons1@sheffield.ac.uk', user_type: 'academic'
)
anna = User.create!(
  username: 'acd24ap', first_name: 'Anna', surname: 'Pakhaliuk',
  email: 'apakhaliuk1@sheffield.ac.uk', user_type: 'academic'
)
# Owen
User.create!(
  username: 'acb23ob', first_name: 'Owen', surname: 'Brooks', email: 'obrooks1@sheffield.ac.uk',
  user_type: 'none'
)

# CCAs
comp_sci = Cca.create!(title: 'Computer Science', description: 'Department of Computer Science',
                       risk_assessment_url: 'http://example.com/risk_assessment_cs.pdf')
math = Cca.create!(title: 'Mathematics', description: 'Department of Mathematics',
                   risk_assessment_url: 'http://example.com/risk_assessment_math.pdf')
physics = Cca.create!(title: 'Physics', description: 'Department of Physics',
                      risk_assessment_url: 'http://example.com/risk_assessment_physics.pdf')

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
  title: 'Health and Safety Training',
  description: 'Mandatory health and safety training for all staff and students.'
)
finance = TrainingModule.create!(
  title: 'Finance Training',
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
  { role_name: 'Project Lead', role_type: RoleTypeAcademic::PROJECT_LEAD }, # 1 - Project lead
  { role_name: 'Student', role_type: RoleTypeAcademic::STUDENT }, # 2 - Student
  { role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER }, # 3 - Finance officer
  { role_name: 'Academic Lead', role_type: RoleTypeAcademic::ACADEMIC_LEAD }, # 4 - Academic lead
  { role_name: 'Custom', role_type: RoleTypeAcademic::CUSTOM }, # 5 - Custom role
  { role_name: 'Safety Officer', role_type: RoleTypeAcademic::SAFETY_OFFICER } # 6 - Safety officer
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

comp_sci_budget = Budget.create_budget("X001", BudgetType::X_ACCOUNT, comp_sci.id, 2990.0, david, "For comp sci")
math_budget = Budget.create_budget("X002", BudgetType::X_ACCOUNT, math.id, 1020.0, david, "Maths budget")
physics_budget = Budget.create_budget("C003", BudgetType::COST_CENTRE, physics.id, 1000.0, david, "Physics budget")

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
  { user_id: eve.id, training_id: finance.id, marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now },
  { user_id: paul.id, training_id: health_safety.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: oscar.id, training_id: finance.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: quincy.id, training_id: health_safety.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now },
  { user_id: rachel.id, training_id: health_safety.id, marker_id: david.id, creator_id: david.id,
    completed_at: Time.zone.now }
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
  { user_id: anna.id, cca_id: comp_sci.id, team_role_id: 1, assigned_by_id: david.id }
]

AcademicAccess.insert_all!(academic_data)

# Purchases

engine_purchase = Purchase.create!(requestor_id: oscar.id, cca: comp_sci, supplier: tech_supplier, budget: comp_sci_budget, brief_description: "Engine for car", purpose: "Make car go vroom", risk_assessment_url: "coolurl.com", technical_file_url: "othercoolurl.com")
coffee_purchase = Purchase.create!(requestor_id: quincy.id, cca: math, supplier: office_essentials, budget: math_budget, brief_description: "Some Coffee for the team", purpose: "Coffee makes us productive", )
phone_purchase = Purchase.create!(requestor_id: eve.id, cca: physics, supplier: lab_equipment, budget: physics_budget, brief_description: "Nuclear Reactor", purpose: "Purely work purposes, promise", )
engine_purchase = Purchase.create!(requestor_id: oscar.id, cca: comp_sci, supplier: tech_supplier,
                                   budget: comp_sci_budget, brief_description: 'Engine for car', purpose: 'Make car go vroom')
coffee_purchase = Purchase.create!(requestor_id: quincy.id, cca: math, supplier: office_essentials,
                                   budget: math_budget, brief_description: 'Some Coffee for the team', purpose: 'Coffee makes us productive')
phone_purchase = Purchase.create!(requestor_id: eve.id, cca: physics, supplier: lab_equipment, budget: physics_budget,
                                  brief_description: 'Nuclear Reactor', purpose: 'Purely work purposes, promise')
hollow_purchase_one = Purchase.create!(requestor_id: alice.id,
                                       cca: comp_sci,
                                       supplier: tech_supplier,
                                       budget: comp_sci_budget,
                                       brief_description: 'Hollow Purchase 1',
                                       purpose: 'Testing purposes')
hollow_purchase_two = Purchase.create!(requestor_id: alice.id,
                                       cca: comp_sci,
                                       supplier: office_essentials,
                                       budget: comp_sci_budget,
                                       brief_description: 'Hollow Purchase 2',
                                       purpose: 'Testing purposes',
                                       technical_file_url: 'https://example.com/technical_file.pdf')
hollow_purchase_three = Purchase.create!(requestor_id: alice.id,
                                         cca: comp_sci,
                                         supplier: lab_equipment,
                                         budget: comp_sci_budget,
                                         brief_description: 'Hollow Purchase 3',
                                         purpose: 'Testing purposes',
                                         risk_assessment_url: 'https://example.com/risk_assessment.pdf')

# Items
items_data = [
  { purchase_id: engine_purchase.id, description: 'Exhaust Manifold', product_code: '2308930',
    product_url: 'http://example.com/exhaust_manifold', quantity: 1, unit_cost: 800.00,
    vat_included: true },
  { purchase_id: engine_purchase.id, description: "Other technical Thing", product_code: "2308938", product_url: "http://example.com/other_thing", quantity: 15, unit_cost: 33.65, vat_included: false},
  { purchase_id: engine_purchase.id, description: 'Battery', product_code: '2308931',
    product_url: 'http://example.com/battery', quantity: 1, unit_cost: 150.00, vat_included: true },
  { purchase_id: engine_purchase.id, description: 'Intake Valve', product_code: '2308932',
    product_url: 'http://example.com/intake_valve', quantity: 4, unit_cost: 50.00,
    vat_included: true },
  { purchase_id: coffee_purchase.id, description: 'Coffee', product_code: '2308933',
    product_url: 'http://example.com/coffee', quantity: 10, unit_cost: 10.00, vat_included: true },
  { purchase_id: phone_purchase.id, description: 'Phone', product_code: '2308934',
    product_url: 'http://example.com/phone', quantity: 1, unit_cost: 200.00, vat_included: true },
  { purchase_id: phone_purchase.id, description: 'Phone', product_code: '2308934',
    product_url: 'http://example.com/phone', quantity: 1, unit_cost: 200.00, vat_included: true },
  {
    purchase_id: hollow_purchase_one.id,
    description: 'Hollow Item 1',
    product_code: '0000001',
    product_url: 'https://example.com/hollow_item',
    quantity: 1,
    unit_cost: 10.00,
    vat_included: true
  },
  {
    purchase_id: hollow_purchase_one.id,
    description: 'Hollow Item 2',
    product_code: '0000002',
    product_url: 'https://example.com/hollow_item',
    quantity: 2,
    unit_cost: 10.00,
    vat_included: false
  },
  {
    purchase_id: hollow_purchase_two.id,
    description: 'Hollow Item 3',
    product_code: '0000003',
    product_url: 'https://example.com/hollow_item',
    quantity: 3,
    unit_cost: 10.00,
    vat_included: false
  },
  {
    purchase_id: hollow_purchase_three.id,
    description: 'Hollow Item 4',
    product_code: '0000004',
    product_url: 'https://example.com/hollow_item',
    quantity: 2,
    unit_cost: 10.00,
    vat_included: true
  },
  {
    purchase_id: hollow_purchase_three.id,
    description: 'Hollow Item 5',
    product_code: '0000005',
    product_url: 'https://example.com/hollow_item',
    quantity: 1,
    unit_cost: 10.00,
    vat_included: true
  },
  {
    purchase_id: hollow_purchase_three.id,
    description: 'Hollow Item 6',
    product_code: '0000006',
    product_url: 'https://example.com/hollow_item',
    quantity: 1,
    unit_cost: 10.00,
    vat_included: true
  }
]

Item.insert_all!(items_data)

# Item Category

int_valve = Item.find_by(product_code: '2308932')
ex_man = Item.find_by(product_code: '2308930')
batt = Item.find_by(product_code: '2308931')
coff = Item.find_by(product_code: '2308933')
phn = Item.find_by(product_code: '2308934')
hollow_one = Item.find_by(product_code: '0000001')
hollow_two = Item.find_by(product_code: '0000002')
hollow_three = Item.find_by(product_code: '0000003')
hollow_four = Item.find_by(product_code: '0000004')
hollow_five = Item.find_by(product_code: '0000005')
hollow_six = Item.find_by(product_code: '0000006')
# Item Category

item_categories_data = [
  { item_id: ex_man.id, category: Category::MECHANICAL },
  { item_id: batt.id, category: Category::ELECTRICAL },
  { item_id: coff.id, category: Category::OTHER },
  { item_id: phn.id, category: Category::SOFTWARE },
  { item_id: ex_man.id, category: Category::MECHANICAL },
  { item_id: ex_man.id, category: Category::MATERIAL },
  { item_id: batt.id, category: Category::ELECTRICAL },
  { item_id: coff.id, category: Category::OTHER },
  { item_id: phn.id, category: Category::SYSTEM },
  {
    item_id: hollow_one.id,
    category: Category::SYSTEM
  },
  {
    item_id: hollow_two.id,
    category: Category::MATERIAL
  },
  {
    item_id: hollow_two.id,
    category: Category::OTHER
  },
  {
    item_id: hollow_three.id,
    category: Category::ELECTRICAL
  },
  {
    item_id: hollow_three.id,
    category: Category::MECHANICAL
  },
  {
    item_id: hollow_three.id,
    category: Category::CIRCUITS
  },
  {
    item_id: hollow_four.id,
    category: Category::SOFTWARE
  },
  {
    item_id: hollow_five.id,
    category: Category::CHEMICAL
  },
  {
    item_id: hollow_five.id,
    category: Category::OTHER
  },
  {
    item_id: hollow_six.id,
    category: Category::OTHER
  }
]

ItemCategory.insert_all!(item_categories_data)

# approval steps
ApprovalStep.create!(reviewer: david, stage: Stage::REQUESTED, purchase: coffee_purchase)
ApprovalStep.create!(reviewer: david, stage: Stage::REQUESTED, purchase: phone_purchase)

ApprovalStep.create!(reviewer: david, stage: Stage::MEE_SAFETY_REVIEW, reviewer_action: ReviewerAction::REQUEST_MORE_INFO, comment: "I am a safety officer and I want to know more about the purpose. \"make car go broom\" isn't very descriptive.", purchase: engine_purchase, updated_at: Time.now)
engine_purchase.update!(purpose: "This is necessary to drive the car forwards", log_creator_id: oscar.id)
ApprovalStep.create!(reviewer: david, stage: Stage::MEE_SAFETY_REVIEW, reviewer_action: ReviewerAction::APPROVE, comment: "Thank you, that makes more sense", purchase: engine_purchase, updated_at: Time.now)
ApprovalStep.create!(reviewer: bob, stage: Stage::MEE_FINANCE_REVIEW, reviewer_action: ReviewerAction::REQUEST_MORE_INFO, comment: "This is not the correct budget", purchase: engine_purchase, updated_at: Time.now)
engine_purchase.update!(budget: math_budget, log_creator_id: oscar.id)
ItemCategory.create!(item: ex_man, category: Category::CIRCUITS, log_creator_id: oscar.id)
int_valve.log_creator_id = oscar.id
int_valve.save!
int_valve.destroy!
ApprovalStep.create!(reviewer: bob, stage: Stage::MEE_FINANCE_REVIEW, reviewer_action: ReviewerAction::APPROVE, comment: nil, purchase: engine_purchase, updated_at: Time.now)
ApprovalStep.create!(reviewer: nil, stage: Stage::ORDER_APPROVED, reviewer_action: nil, comment: nil, purchase: engine_purchase, updated_at: Time.now)


# Add ApprovalSteps for hollow purchases for cca purchases page testing
ApprovalStep.create(purchase_id: hollow_purchase_one.id, stage: Stage::ORDER_PLACED)
ApprovalStep.create(purchase_id: hollow_purchase_two.id, stage: Stage::ORDER_APPROVED, reviewer_action: ReviewerAction::APPROVE, reviewer_id: david.id)
ApprovalStep.create(purchase_id: hollow_purchase_three.id, stage: Stage::ORDER_APPROVED, reviewer_action: ReviewerAction::DECLINE, reviewer_id: david.id, comment: 'This purchase is not approved due to safety concerns.')

hollow_purchase_one.log_creator_id = david.id
hollow_purchase_two.log_creator_id = david.id
hollow_purchase_three.log_creator_id = david.id
hollow_purchase_one.update_attribute(:approval_step_id, ApprovalStep.find_by(purchase_id: hollow_purchase_one.id).id)
hollow_purchase_two.update_attribute(:approval_step_id, ApprovalStep.find_by(purchase_id: hollow_purchase_two.id).id)
hollow_purchase_three.update_attribute(:approval_step_id, ApprovalStep.find_by(purchase_id: hollow_purchase_three.id).id)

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
