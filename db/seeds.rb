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

# ------------------------------------------------------------------------------
# Real Users
# ------------------------------------------------------------------------------

james = User.create!(
  username: 'el1jss', first_name: 'James', surname: 'Screaton',
  email: 'j.screaton@sheffield.ac.uk', user_type: UserType::STAFF
)

# Team 29 Users ---------

conrad = User.create!(
  username: 'aca24cr', first_name: 'Conrad', surname: 'Robinson',
  email: 'crobinson6@sheffield.ac.uk', user_type: UserType::STAFF
)
saul = User.create!(
  username: 'ace23st', first_name: 'Saul', surname: 'Theohari',
  email: 'sigmaballs@eg.com', user_type: UserType::ACADEMIC
)
estella = User.create!(
  username: 'acb23ep', first_name: 'Estella', surname: 'Perkons',
  email: 'eperkons1@sheffield.ac.uk', user_type: UserType::STAFF
)
anna = User.create!(
  username: 'acd24ap', first_name: 'Anna', surname: 'Pakhaliuk',
  email: 'apakhaliuk1@sheffield.ac.uk', user_type: UserType::ACADEMIC
)
owen = User.create!(
  username: 'acb23ob', first_name: 'Owen', surname: 'Brooks',
  email: 'obrooks1@sheffield.ac.uk', user_type: UserType::NONE
)

harry = User.create!(
  username: 'aca24hej', first_name: 'Harry', surname: 'James',
  email: 'hejames2006@sheffield.ac.uk', user_type: UserType::STAFF
)

# ------------------------------------------------------------------------------
# Demo Users
# ------------------------------------------------------------------------------

# No-Type-Assigned Users ---------

User.create!(
  username: 'Steve222', first_name: 'Steve', surname: 'Garcia',
  email: 'steve@example.com', user_type: UserType::NONE
)

# Staff Users ---------

bob = User.create!(
  username: 'Bob123', first_name: 'Bob', surname: 'Johnson',
  email: 'bob@example.com', user_type: UserType::STAFF
)
david = User.create!(
  username: 'David789', first_name: 'David', surname: 'Wilson',
  email: 'david@example.com', user_type: UserType::STAFF
)
frank = User.create!(
  username: 'Frank654', first_name: 'Frank', surname: 'Miller',
  email: 'frank@example.com', user_type: UserType::STAFF
)
george = User.create!(
  username: 'George987', first_name: 'George', surname: 'Garcia',
  email: 'george@example.com', user_type: UserType::STAFF
)

isobel = User.create!(
  username: 'Isobel222', first_name: 'Isobel', surname: 'Philpott',
  email: 'isobel@example.com', user_type: UserType::STAFF
)
jordan = User.create!(
  username: 'Jordan284', first_name: 'Jordan', surname: 'Kalman',
  email: 'jordan@example.com', user_type: UserType::STAFF
)

# Academic Users ---------

alice = User.create!(
  username: 'Alice128', first_name: 'Alice', surname: 'Smith',
  email: 'alicesmith1@Sheffield.com', user_type: UserType::ACADEMIC
)
charlie = User.create!(
  username: 'Charlie456', first_name: 'Charlie', surname: 'Brown',
  email: 'charlie@example.com', user_type: UserType::ACADEMIC
)
eve = User.create!(
  username: 'Eve321', first_name: 'Eve', surname: 'Davis',
  email: 'eve@example.com', user_type: UserType::ACADEMIC
)
jacob = User.create!(
  username: 'Jacob333', first_name: 'Jacob', surname: 'Anderson',
  email: 'jacob@example.com', user_type: UserType::ACADEMIC
)
kate = User.create!(
  username: 'Kate444', first_name: 'Kate', surname: 'Thomas',
  email: 'kate@example.com', user_type: UserType::ACADEMIC
)
lisa = User.create!(
  username: 'Lisa555', first_name: 'Lisa', surname: 'Taylor',
  email: 'lisa@example.com', user_type: UserType::ACADEMIC
)
michael = User.create!(
  username: 'Michael666', first_name: 'Michael', surname: 'Moore',
  email: 'michael@example.com', user_type: UserType::ACADEMIC
)
nancy = User.create!(
  username: 'Nancy777', first_name: 'Nancy', surname: 'Jackson',
  email: 'nancy@example.com', user_type: UserType::ACADEMIC
)
oscar = User.create!(
  username: 'Oscar888', first_name: 'Oscar', surname: 'White',
  email: 'oscar@example.com', user_type: UserType::ACADEMIC
)
paul = User.create!(
  username: 'Paul999', first_name: 'Paul', surname: 'Harris',
  email: 'paul@example.com', user_type: UserType::ACADEMIC
)
quincy = User.create!(
  username: 'Quincy000', first_name: 'Quincy', surname: 'Martin',
  email: 'quincy@example.com', user_type: UserType::ACADEMIC
)
rachel = User.create!(
  username: 'Rachel111', first_name: 'Rachel', surname: 'Thompson',
  email: 'rachel@example.com', user_type: UserType::ACADEMIC
)
abe = User.create!(
  username: 'Abe341', first_name: 'Abe', surname: 'Labe',
  email: 'abe@example.com', user_type: UserType::ACADEMIC
)
graham = User.create!(
  username: 'Graham633', first_name: 'Graham', surname: 'White',
  email: 'graham@example.com', user_type: UserType::ACADEMIC
)
candy = User.create!(
  username: 'Candy222', first_name: 'Candy', surname: 'Morris',
  email: 'candy@example.com', user_type: UserType::ACADEMIC
)
lola = User.create!(
  username: 'Lola330', first_name: 'Lola', surname: 'Plant',
  email: 'lola@example.com', user_type: UserType::ACADEMIC
)
orson = User.create!(
  username: 'Orson533', first_name: 'Orson', surname: 'Maxwell',
  email: 'orson@example.com', user_type: UserType::ACADEMIC
)
jax = User.create!(
  username: 'Jax678', first_name: 'Jax', surname: 'Jackson',
  email: 'jax@example.com', user_type: UserType::ACADEMIC
)
maia = User.create!(
  username: 'maia222', first_name: 'Maia', surname: 'Maeson',
  email: 'maia@example.com', user_type: UserType::ACADEMIC
)

# Team 29 Users ---------

conrad = User.create!(
  username: 'aca24cr', first_name: 'Conrad', surname: 'Robinson',
  email: 'crobinson6@sheffield.ac.uk', user_type: UserType::ACADEMIC
)
saul = User.create!(
  username: 'ace23st', first_name: 'Saul', surname: 'Theohari',
  email: 'sigmaballs@eg.com', user_type: UserType::ACADEMIC
)
estella = User.create!(
  username: 'acb23ep', first_name: 'Estella', surname: 'Perkons',
  email: 'eperkons1@sheffield.ac.uk', user_type: UserType::ACADEMIC
)
anna = User.create!(
  username: 'acd24ap', first_name: 'Anna', surname: 'Pakhaliuk',
  email: 'apakhaliuk1@sheffield.ac.uk', user_type: UserType::ACADEMIC
)
owen = User.create!(
  username: 'acb23ob', first_name: 'Owen', surname: 'Brooks',
  email: 'obrooks1@sheffield.ac.uk', user_type: UserType::NONE
)

harry = User.create!(
  username: 'aca24hej', first_name: 'Harry', surname: 'James',
  email: 'hejames1@sheffield.ac.uk', user_type: UserType::STAFF
)

# ------------------------------------------------------------------------------
# Staff Assignments
# ------------------------------------------------------------------------------

staff_access_data = [
  { user_id: george.id, role: RoleMee::FINANCE_COORDINATOR, assigned_by_id: david.id },
  { user_id: bob.id, role: RoleMee::FINANCE_TEAM, assigned_by_id: david.id },
  { user_id: harry.id, role: RoleMee::SAFETY_COORDINATOR, assigned_by_id: david.id },
  { user_id: frank.id, role: RoleMee::SAFETY_TEAM, assigned_by_id: david.id },
  { user_id: david.id, role: RoleMee::ADMIN_TEAM, assigned_by_id: david.id },
  { user_id: isobel.id, role: RoleMee::READ_ONLY_REVIEWER, assigned_by_id: david.id },
  { user_id: jordan.id, role: RoleMee::CCA_TECHNICIAN, assigned_by_id: david.id },
  { user_id: anna.id, role: RoleMee::SAFETY_COORDINATOR, assigned_by_id: david.id },
  { user_id: estella.id, role: RoleMee::ADMIN_TEAM, assigned_by_id: david.id },
  { user_id: james.id, role: RoleMee::FINANCE_TEAM, assigned_by_id: david.id },
{ user_id: conrad.id, role: RoleMee::FINANCE_TEAM, assigned_by_id: david.id },
]
StaffAccess.insert_all!(staff_access_data)

# ------------------------------------------------------------------------------
# Training
# ------------------------------------------------------------------------------

health_safety = TrainingModule.create!(
  title: 'Health and Safety',
  description: 'Mandatory health and safety training for all staff and students.',
  training_type: TrainingType::SAFETY
)
finance = TrainingModule.create!(
  title: 'Finance',
  description: 'Training on data protection and privacy regulations.',
  training_type: TrainingType::FINANCE
)
driving = TrainingModule.create!(
  title: "Driver's License",
  description: 'Training on getting a license.',
  training_type: TrainingType::CUSTOM
)

assigned_training = [
  { user_id: alice.id, training_id: health_safety.id,
    marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now },
  { user_id: eve.id, training_id: finance.id,
    marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now },
  { user_id: paul.id, training_id: driving.id,
    marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now },
  { user_id: oscar.id, training_id: finance.id,
    marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now },
  { user_id: saul.id, training_id: finance.id,
    marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now },
  { user_id: conrad.id, training_id: finance.id,
    marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now },

]
AssignedTraining.insert_all!(assigned_training)

AssignedTraining.create!(
  user_id: anna.id, training_id: finance.id, marker_id: david.id, creator_id: david.id, completed_at: Time.zone.now
)

AssignedTraining.create!(
  user_id: quincy.id, training_id: health_safety.id, creator_id: david.id
)
AssignedTraining.create(
  user_id: rachel.id, training_id: health_safety.id, creator_id: david.id
)

# ------------------------------------------------------------------------------
# CCAs, Budgets
# ------------------------------------------------------------------------------

comp_sci = Cca.create!(
  title: 'Computer Science', description: 'Department of Computer Science',
  risk_assessment_url: 'http://example.com/risk_assessment_cs.pdf'
)
comp_sci_budget = Budget.create_budget(
  'C001', BudgetType::COST_CENTRE, comp_sci.id, 2990.0, david.id, 'Comp Sci Budget'
)
comp_sci_more_money = Budget.create_budget(
  'X123', BudgetType::X_ACCOUNT, comp_sci.id, 4000.0, david.id, 'For unserious purchases only'
)

math = Cca.create!(
  title: 'Mathematics', description: 'Department of Mathematics',
  risk_assessment_url: 'http://example.com/risk_assessment_math.pdf'
)
math_budget = Budget.create_budget(
  'X002', BudgetType::X_ACCOUNT, math.id, 1020.0, david.id, 'Maths budget'
)

physics = Cca.create!(
  title: 'Physics', description: 'Department of Physics',
  risk_assessment_url: 'http://example.com/risk_assessment_physics.pdf'
)
physics_budget = Budget.create_budget(
  'C003', BudgetType::COST_CENTRE, physics.id, 1000.0, david.id, 'Physics budget'
)

# ------------------------------------------------------------------------------
# CCA Assignments + Roles
# ------------------------------------------------------------------------------

team_roles = [
  { role_name: 'Project Lead', role_type: RoleTypeAcademic::PROJECT_LEAD }, # 1 - Project lead
  { role_name: 'Student', role_type: RoleTypeAcademic::STUDENT }, # 2 - Student
  { role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER }, # 3 - Finance officer
  { role_name: 'Academic Lead', role_type: RoleTypeAcademic::ACADEMIC_LEAD }, # 4 - Academic lead
  { role_name: 'Custom', role_type: RoleTypeAcademic::CUSTOM }, # 5 - Custom role
  { role_name: 'Safety Officer', role_type: RoleTypeAcademic::SAFETY_OFFICER } # 6 - Safety officer
]
TeamRole.upsert_all(team_roles)

academic_data = [
  { user_id: alice.id, cca_id: comp_sci.id, team_role_id: TeamRole.where(role_name: 'Project Lead').first.id, assigned_by_id: david.id }, # 1 - Project lead
  { user_id: charlie.id, cca_id: comp_sci.id, team_role_id: TeamRole.where(role_name: 'Academic Lead').first.id, assigned_by_id: david.id }, # 4 - Academic lead
  { user_id: oscar.id, cca_id: comp_sci.id, team_role_id: TeamRole.where(role_name: 'Finance Officer').first.id, assigned_by_id: david.id }, # 3 - Finance officer
  { user_id: lisa.id, cca_id: comp_sci.id, team_role_id: TeamRole.where(role_name: 'Project Lead').first.id, assigned_by_id: david.id }, # 1 - Project lead
  { user_id: paul.id, cca_id: math.id, team_role_id: TeamRole.where(role_name: 'Safety Officer').first.id, assigned_by_id: david.id }, # 6 - Safety officer
  { user_id: nancy.id, cca_id: math.id, team_role_id: TeamRole.where(role_name: 'Academic Lead').first.id, assigned_by_id: david.id }, # 4 - Academic lead
  { user_id: kate.id, cca_id: math.id, team_role_id: TeamRole.where(role_name: 'Project Lead').first.id, assigned_by_id: david.id }, # 1 - Project lead
  { user_id: quincy.id, cca_id: math.id, team_role_id: TeamRole.where(role_name: 'Finance Officer').first.id, assigned_by_id: david.id }, # 3 - Finance officer
  { user_id: jacob.id, cca_id: physics.id, team_role_id: TeamRole.where(role_name: 'Project Lead').first.id, assigned_by_id: david.id }, # 1 - Project lead
  { user_id: michael.id, cca_id: physics.id, team_role_id: TeamRole.where(role_name: 'Academic Lead').first.id, assigned_by_id: david.id }, # 4 - Academic lead
  { user_id: eve.id, cca_id: physics.id, team_role_id: TeamRole.where(role_name: 'Finance Officer').first.id, assigned_by_id: david.id }, # 3 - Finance officer
  { user_id: rachel.id, cca_id: physics.id, team_role_id: TeamRole.where(role_name: 'Safety Officer').first.id, assigned_by_id: david.id }, # 6 - Safety officer
  { user_id: saul.id, cca_id: comp_sci.id, team_role_id: TeamRole.where(role_name: 'Custom').first.id, assigned_by_id: david.id }, # 5 - Custom role
  { user_id: anna.id, cca_id: comp_sci.id, team_role_id: TeamRole.where(role_name: 'Project Lead').first.id, assigned_by_id: david.id }, # 1 - Project lead
  # { user_id: conrad.id, cca_id: comp_sci.id, team_role_id: TeamRole.where(role_name: 'Project Lead').first.id, assigned_by_id: david.id },
]
AcademicAccess.insert_all!(academic_data)

# ------------------------------------------------------------------------------
# Suppliers
# ------------------------------------------------------------------------------

tech_supplier = Supplier.create!(
  supplier_name: 'Tech Supplies Inc.', supplier_code: 'TS001', trusted: true
)
office_essentials = Supplier.create!(
  supplier_name: 'Office Essentials Ltd.', supplier_code: 'OE002', trusted: false
)
lab_equipment = Supplier.create!(
  supplier_name: 'Lab Equipment Co.', supplier_code: 'LE003', trusted: true
)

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

# ------------------------------------------------------------------------------
# Purchases, Items, Approval Steps
# ------------------------------------------------------------------------------

# Purchases ---------

engine_purchase = Purchase.create!(
  requestor_id: oscar.id, cca: comp_sci, supplier: tech_supplier, budget: comp_sci_more_money,
  brief_description: 'Engine for car', purpose: 'Make car go vroom',
  risk_assessment_url: 'coolurl.com', technical_file_url: 'othercoolurl.com'
)
pcb_purchase = Purchase.create!(
  requestor_id: saul.id, cca: comp_sci, supplier: tech_supplier, budget: comp_sci_budget,
  brief_description: 'PCB Boards', purpose: 'PCB board stuff'
)
energy_purchase = Purchase.create!(
  requestor_id: oscar.id, cca: comp_sci, supplier: office_essentials, budget: comp_sci_budget,
  brief_description: 'Energy Drinks', purpose: 'Will give the team energy to complete their tasks.',
  untrusted_supplier_reason: 'They seemed fine in my opinion, they were so much cheaper than every other supplier'
)
peripherals_purchase = Purchase.create!(
  requestor_id: oscar.id, cca: comp_sci, supplier: office_essentials, budget: comp_sci_budget,
  brief_description: 'Peripherals for our custom setups', purpose: "Needed in order to be able to interact with the custom, homemade setups we're building",
  untrusted_supplier_reason: 'They are the only supplier who seem to sell keyboards with kettle plug connectors (trust me, we need them to be kettle plugs)'
)
coffee_purchase = Purchase.create!(
  requestor_id: quincy.id, cca: math, supplier: office_essentials, budget: math_budget,
  brief_description: 'Some Coffee for the team', purpose: 'Coffee makes us productive',
  untrusted_supplier_reason: 'comffee'
)
phone_purchase = Purchase.create!(
  requestor_id: eve.id, cca: physics, supplier: lab_equipment, budget: physics_budget,
  brief_description: 'Nuclear Reactor', purpose: 'Purely work purposes, promise'
)
filament_purchase = Purchase.create!(
  requestor_id: eve.id, cca: physics, supplier: tech_supplier, budget: physics_budget,
  brief_description: 'Filament for 3D-printed physics models', purpose: 'Used for academic demonstrations'
)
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


# Items ---------

items_data = [
  { purchase_id: engine_purchase.id, description: 'Exhaust Manifold',
    product_code: '2308930', product_url: 'http://example.com/exhaust_manifold',
    quantity: 1, unit_cost: 800.00, vat_included: true },
  { purchase_id: engine_purchase.id, description: 'Battery',
    product_code: '2308931', product_url: 'http://example.com/battery',
    quantity: 1, unit_cost: 150.00, vat_included: true },
  { purchase_id: engine_purchase.id, description: 'Intake Valve',
    product_code: '2308932', product_url: 'http://example.com/intake_valve',
    quantity: 4, unit_cost: 50.00, vat_included: true },
  { purchase_id: pcb_purchase.id, description: 'PCB Board',
    product_code: '8444732', product_url: 'http://example.com/pcb-board',
    quantity: 16, unit_cost: 8.32, vat_included: true },
  { purchase_id: pcb_purchase.id, description: 'Red Wires',
    product_code: '134234', product_url: 'http://example.com/red-wires',
    quantity: 50, unit_cost: 0.20, vat_included: true },
  { purchase_id: pcb_purchase.id, description: 'Blue Wires',
    product_code: '234234', product_url: 'http://example.com/blue-wires',
    quantity: 50, unit_cost: 0.20, vat_included: true },
  { purchase_id: pcb_purchase.id, description: 'White Wires',
    product_code: '233454', product_url: 'http://example.com/white-wires',
    quantity: 50, unit_cost: 0.20, vat_included: true },
  { purchase_id: energy_purchase.id, description: 'Redbull',
    product_code: '1111', product_url: 'http://example.com/redbull',
    quantity: 10, unit_cost: 1.99, vat_included: true },
  { purchase_id: energy_purchase.id, description: 'Redbull Zero Sugar',
    product_code: '1112', product_url: 'http://example.com/redbull-zero-sugar',
    quantity: 10, unit_cost: 1.99, vat_included: true },
  { purchase_id: peripherals_purchase.id, description: 'Keyboard',
    product_code: 'qwerty', product_url: 'http://example.com/qwerty-keyboard',
    quantity: 3, unit_cost: 21.99, vat_included: true },
  { purchase_id: peripherals_purchase.id, description: 'Razer Mouse',
    product_code: 'R001', product_url: 'http://example.com/razer-mouse',
    quantity: 3, unit_cost: 23.59, vat_included: true },
  { purchase_id: peripherals_purchase.id, description: 'HP Monitor',
    product_code: 'HPZ2', product_url: 'http://example.com/hp-monitor',
    quantity: 3, unit_cost: 49.99, vat_included: true },
  { purchase_id: coffee_purchase.id, description: 'Coffee',
    product_code: '2308933', product_url: 'http://example.com/coffee',
    quantity: 2, unit_cost: 10.00, vat_included: true },
  { purchase_id: coffee_purchase.id, description: 'Decaffeinated Coffee',
    product_code: '2308532', product_url: 'http://example.com/coffee-decaf',
    quantity: 1, unit_cost: 10.00, vat_included: true },
  { purchase_id: phone_purchase.id, description: 'Phone',
    product_code: '2308934', product_url: 'http://example.com/phone',
    quantity: 1, unit_cost: 200.00, vat_included: true },
  { purchase_id: filament_purchase.id, description: 'Red Filament',
    product_code: '1234', product_url: 'http://example.com/red_filament',
    quantity: 5, unit_cost: 5.50, vat_included: true },
  { purchase_id: filament_purchase.id, description: 'Grey Filament',
    product_code: '1235', product_url: 'http://example.com/grey_filament',
    quantity: 5, unit_cost: 5.50, vat_included: true },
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

# Item Categories ---------

ex_man = Item.find_by(product_code: '2308930')
batt = Item.find_by(product_code: '2308931')
int_valve = Item.find_by(product_code: '2308932')
pcb = Item.find_by(product_code: '8444732')
red = Item.find_by(product_code: '134234')
blue = Item.find_by(product_code: '234234')
white = Item.find_by(product_code: '233454')
rb = Item.find_by(product_code: '1111')
rb_zs = Item.find_by(product_code: '1112')
keyboard = Item.find_by(product_code: 'qwerty')
mouse = Item.find_by(product_code: 'R001')
monitor = Item.find_by(product_code: 'HPZ2')
coff = Item.find_by(product_code: '2308933')
decaf = Item.find_by(product_code: '2308532')
phn = Item.find_by(product_code: '2308934')
fil_r = Item.find_by(product_code: '1234')
fil_g = Item.find_by(product_code: '1235')
hollow_one = Item.find_by(product_code: '0000001')
hollow_two = Item.find_by(product_code: '0000002')
hollow_three = Item.find_by(product_code: '0000003')
hollow_four = Item.find_by(product_code: '0000004')
hollow_five = Item.find_by(product_code: '0000005')
hollow_six = Item.find_by(product_code: '0000006')

item_categories_data = [
  { item_id: ex_man.id, category: Category::WIRING },
  { item_id: batt.id, category: Category::CHEMICAL },
  { item_id: int_valve.id, category: Category::MECHANICAL },
  { item_id: pcb.id, category: Category::ELECTRICAL },
  { item_id: pcb.id, category: Category::CIRCUITS },
  { item_id: red.id, category: Category::WIRING },
  { item_id: blue.id, category: Category::WIRING },
  { item_id: white.id, category: Category::WIRING },
  { item_id: rb.id, category: Category::OTHER },
  { item_id: rb_zs.id, category: Category::OTHER },
  { item_id: keyboard.id, category: Category::ELECTRICAL },
  { item_id: mouse.id, category: Category::ELECTRICAL },
  { item_id: monitor.id, category: Category::ELECTRICAL },
  { item_id: coff.id, category: Category::OTHER },
  { item_id: decaf.id, category: Category::OTHER },
  { item_id: phn.id, category: Category::SYSTEM },
  { item_id: phn.id, category: Category::ELECTRICAL },
  { item_id: fil_r.id, category: Category::MATERIAL },
  { item_id: fil_g.id, category: Category::MATERIAL },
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

# Base Approval Steps ---------

[engine_purchase, pcb_purchase, energy_purchase, peripherals_purchase, coffee_purchase, phone_purchase,
 filament_purchase].each do |purchase|
  ApprovalStep.create!(reviewer: purchase.requestor, purchase: purchase, stage: Stage::REQUESTED)
  current_step = ApprovalStep.create!(purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW, updated_at: Time.now)
  purchase.update_columns(approval_step_id: current_step.id)
end

# ENGINE --- ready to be ordered by CCA technician

# safety asks for more info
engine_purchase.current_step.update!(
  reviewer: frank, reviewer_action: ReviewerAction::REQUEST_MORE_INFO,
  comment: "I am a safety officer and I want to know more about the purpose. \"make car go broom\" isn't very descriptive.", updated_at: Time.now
)
# more info given to safety
engine_purchase.update!(
  purpose: 'This is necessary to drive the car forwards', log_creator_id: oscar.id
)
# safety approves the change
ApprovalStep.create!(
  reviewer: frank, stage: Stage::MEE_SAFETY_REVIEW, reviewer_action: ReviewerAction::APPROVE,
  comment: 'Purpose was updated and now adequately reflects the purchasing intentions.', purchase: engine_purchase, updated_at: Time.now
)
# finance asks for more info
ApprovalStep.create!(
  reviewer: bob, stage: Stage::MEE_FINANCE_REVIEW, reviewer_action: ReviewerAction::REQUEST_MORE_INFO,
  comment: "This is not the correct budget to use; your X-account should only be used for 'unserious' purposes.", purchase: engine_purchase, updated_at: Time.now
)
before_step = ApprovalStep.create!(
  stage: Stage::MEE_FINANCE_REVIEW, purchase: engine_purchase, updated_at: Time.now
)
# more info given to finance
engine_purchase.update!(
  budget: comp_sci_budget, log_creator_id: oscar.id
)
# requestor edits the purchase
ItemCategory.create!(
  item: ex_man, category: Category::CIRCUITS, log_creator_id: oscar.id
)
int_valve.log_creator_id = oscar.id
int_valve.save!
int_valve.destroy!
# finance approves the changes
before_step.update!(
  reviewer: bob, reviewer_action: ReviewerAction::APPROVE, updated_at: Time.now
)
# ready to be ordered by CCA technician
engine_recent_step = ApprovalStep.create!(
  reviewer: nil, stage: Stage::ORDER_APPROVED, reviewer_action: nil,
  comment: nil, purchase: engine_purchase, updated_at: Time.now
)
engine_purchase.update_columns(approval_step_id: engine_recent_step.id)

# the old steps that i didn't just want to get rid of, but i think they're incorrect vv
# ApprovalStep.create!(reviewer: david, stage: Stage::REQUESTED, purchase: coffee_purchase)
# ApprovalStep.create!(reviewer: david, stage: Stage::REQUESTED, purchase: phone_purchase)
# ApprovalStep.create!(reviewer: david, purchase: engine_purchase, stage: Stage::REQUESTED)
# ApprovalStep.create!(reviewer: david, stage: Stage::MEE_SAFETY_REVIEW, reviewer_action: ReviewerAction::REQUEST_MORE_INFO, comment: "I am a safety officer and I want to know more about the purpose. \"make car go broom\" isn't very descriptive.", purchase: engine_purchase, updated_at: Time.now)
# engine_purchase.update!(purpose: "This is necessary to drive the car forwards", log_creator_id: oscar.id)
# ApprovalStep.create!(reviewer: david, stage: Stage::MEE_SAFETY_REVIEW, reviewer_action: ReviewerAction::APPROVE, comment: "Thank you, that makes more sense", purchase: engine_purchase, updated_at: Time.now)
# ApprovalStep.create!(reviewer: bob, stage: Stage::MEE_FINANCE_REVIEW, reviewer_action: ReviewerAction::REQUEST_MORE_INFO, comment: "This is not the correct budget", purchase: engine_purchase, updated_at: Time.now)
# engine_purchase.update!(budget: math_budget, log_creator_id: oscar.id)
# ItemCategory.create!(item: ex_man, category: Category::CIRCUITS, log_creator_id: oscar.id)
# int_valve.log_creator_id = oscar.id
# int_valve.save!
# int_valve.destroy!
# ApprovalStep.create!(reviewer: bob, stage: Stage::MEE_FINANCE_REVIEW, reviewer_action: ReviewerAction::APPROVE, comment: nil, purchase: engine_purchase, updated_at: Time.now)
# ApprovalStep.create!(reviewer: nil, stage: Stage::ORDER_APPROVED, reviewer_action: nil, comment: nil, purchase: engine_purchase, updated_at: Time.now)

# PCB --- requestor needs to provide info to safety

# safety asks for more info
pcb_purchase.current_step.update!(
  reviewer: frank, reviewer_action: ReviewerAction::REQUEST_MORE_INFO,
  comment: "Aren't these going to blow up?", updated_at: Time.now
)
# create blank step and update the purchase current step
pcb_purchase.update_columns(:approval_step_id => ApprovalStep.create!(reviewer: nil, stage: Stage::MEE_SAFETY_REVIEW, reviewer_action: nil, purchase: pcb_purchase).id)

# ENERGY --- request declined

# safety declines
energy_purchase.current_step.update!(
  reviewer: frank, reviewer_action: ReviewerAction::DECLINE,
  comment: 'This much caffeine and sugar is unsafe, and cannot be paid for or approved in any way by the university.', updated_at: Time.now
)

# PHONE --- purchase request completed

# safety approves
phone_purchase.current_step.update!(
  reviewer: frank, reviewer_action: ReviewerAction::APPROVE, updated_at: Time.now
)
# finance approves
ApprovalStep.create!(
  reviewer: bob, stage: Stage::MEE_FINANCE_REVIEW, reviewer_action: ReviewerAction::APPROVE,
  purchase: phone_purchase, updated_at: Time.now
)
# technician orders the item
ApprovalStep.create!(
  stage: Stage::ORDER_APPROVED, purchase: phone_purchase, updated_at: Time.now,
  reviewer: jordan, reviewer_action: ReviewerAction::APPROVE
)
# purchase request complete
phone_recent_step = ApprovalStep.create!(
  stage: Stage::ORDER_PLACED, purchase: phone_purchase, updated_at: Time.now
)
phone_purchase.update_columns(approval_step_id: phone_recent_step.id)

# Add ApprovalSteps for hollow purchases for cca purchases page testing
ApprovalStep.create(purchase_id: hollow_purchase_one.id, stage: Stage::ORDER_PLACED)
ApprovalStep.create(purchase_id: hollow_purchase_two.id, stage: Stage::ORDER_APPROVED,
                    reviewer_action: ReviewerAction::APPROVE, reviewer_id: david.id)
ApprovalStep.create(purchase_id: hollow_purchase_three.id, stage: Stage::ORDER_APPROVED,
                    reviewer_action: ReviewerAction::DECLINE, reviewer_id: david.id,
                    comment: 'This purchase is not approved due to safety concerns.')

hollow_purchase_one.log_creator_id = david.id
hollow_purchase_two.log_creator_id = david.id
hollow_purchase_three.log_creator_id = david.id
hollow_purchase_one.update_attribute(:approval_step_id, ApprovalStep.find_by(purchase_id: hollow_purchase_one.id).id)
hollow_purchase_two.update_attribute(:approval_step_id, ApprovalStep.find_by(purchase_id: hollow_purchase_two.id).id)
hollow_purchase_three.update_attribute(:approval_step_id, ApprovalStep.find_by(purchase_id: hollow_purchase_three.id).id)

hollow_purchase_two.update_attribute(:approval_step_id, ApprovalStep.create(purchase_id: hollow_purchase_two.id, stage: Stage::ORDER_PLACED).id)

# FILAMENT --- needs reviewing by finance

# safety approves
filament_purchase.current_step.update!(
  reviewer: frank, reviewer_action: ReviewerAction::APPROVE, updated_at: Time.now
)
# finance step created
fil_recent_step = ApprovalStep.create!(
  stage: Stage::MEE_FINANCE_REVIEW, purchase: filament_purchase, updated_at: Time.now
)
filament_purchase.update_columns(approval_step_id: fil_recent_step.id)



# ------------------------------------------------------------------------------
# Notifications
# ------------------------------------------------------------------------------

purchase_request_approved = Notification.create!(
  title: 'Purchase Request Approved', message: 'Your purchase request has been approved.', priority: Priority::NOT_URGENT
)
purchase_request_rejected = Notification.create!(
  title: 'Purchase Request Rejected', message: 'Your purchase request has been rejected.', priority: Priority::URGENT
)
budget_update = Notification.create!(
  title: 'Budget Update', message: 'Your budget has been updated.', priority: Priority::URGENT
)
purchase_request_new = Notification.create!(
  title: 'New Purchase Request', message: 'A new purchase request has been made by this cca.', priority: Priority::NOT_URGENT
)
purchase_request_reached_reviewer = Notification.create!(
  title: 'Purchase Request Under Review', message: 'Your purchase request is currently being reviewed.', priority: Priority::URGENT
)
purchase_unable_to_review = Notification.create!(
  title: 'Unable To Order', message: 'Unable to order your requested items due to shipping laws.', priority: Priority::URGENT
)
budget_warning = Notification.create!(
  title: 'Budget Warning', message: 'This would tip you over your allocated budget.', priority: Priority::NOT_URGENT
)
purchase_request_more_info = Notification.create!(
  title: 'More Info Needed', message: 'We require more information for this purchase request.', priority: Priority::URGENT
)
budget_too_low = Notification.create!(
  title: 'Budget Too Low', message: 'WARNING : this request will send your budget to below 0.', priority: Priority::URGENT
)
budgets_exhausted = Notification.create!(
  title: 'Budgets Exhausted', message: 'WARNING : this request will exhaust all your budgets.', priority: Priority::URGENT
)
purchase_incompatible = Notification.create!(
  title: 'Incompatible Items', message: 'Some of the items in this purchase request are incompatible with each other.', priority: Priority::URGENT
)

user_notifications_data = [
  { receiver_id: harry.id, notification_id: purchase_request_approved.id },
  { receiver_id: harry.id, notification_id: purchase_request_rejected.id },
  { receiver_id: harry.id, notification_id: budget_update.id },
  { receiver_id: harry.id, notification_id: purchase_request_new.id },
  { receiver_id: harry.id, notification_id: budget_warning.id },
  { receiver_id: harry.id, notification_id: purchase_request_reached_reviewer.id },
  { receiver_id: harry.id, notification_id: purchase_unable_to_review.id },
  { receiver_id: harry.id, notification_id: purchase_request_more_info.id },
  { receiver_id: harry.id, notification_id: budgets_exhausted.id },
  { receiver_id: harry.id, notification_id: budget_too_low.id },
  { receiver_id: harry.id, notification_id: purchase_incompatible.id }
]
UserNotification.insert_all!(user_notifications_data)
