# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: "Star Wars" }, { name: "Lord of the Rings" }])
#   Character.create(name: "Luke", movie: movies.first)

# Created some sample users
User.create!(username: "Alice128", first_name: "Alice", surname: "Smith", email: "alice@example.com", user_type: "Student")
User.create!(username: "Bob123", first_name: "Bob", surname: "Johnson", email: "bob@example.com", user_type: "MEE Staff") 
User.create!(username: "Charlie456", first_name: "Charlie", surname: "Brown", email: "charlie@example.com", user_type: "Academic Staff")
User.create!(username: "David789", first_name: "David", surname: "Wilson", email: "david@example.com", user_type: "Global Manager")

# Created some sample CCAs
Cca.create!(title: "Computer Science", description: "Department of Computer Science", risk_assessment_url: "http://example.com/risk_assessment_cs.pdf", created_at: Time.now)
Cca.create!(title: "Mathematics", description: "Department of Mathematics", risk_assessment_url: "http://example.com/risk_assessment_math.pdf", created_at: Time.now)
Cca.create!(title: "Physics", description: "Department of Physics", risk_assessment_url: "http://example.com/risk_assessment_physics.pdf", created_at: Time.now)

# Created some sample Suppliers
Supplier.create!(supplier_name: "Tech Supplies Inc.", trusted: true, created_at: Time.now)
Supplier.create!(supplier_name: "Office Essentials Ltd.", trusted: false, created_at: Time.now)
Supplier.create!(supplier_name: "Lab Equipment Co.", trusted: true, created_at: Time.now)

# Created some sample TrainingModules

TrainingModule.create!( title: "Health and Safety Training", description: "Mandatory health and safety training for all staff and students.")
TrainingModule.create!( title: "Finance Training", description: "Training on data protection and privacy regulations.")

# This data depends on the data above

# Created some sample Budgets
#Budgets.create(BudgetID: 1, CCAID: 1, BudgetDataID: 1, BudgetType: "X-Account", CostCode: "X001", CreatedAt: Time.now)
#Budgets.create(BudgetID: 2, CCAID: 2, BudgetDataID: 2, BudgetType: "CostCentre", CostCode: "C001", CreatedAt: Time.now)
#Budgets.create(BudgetID: 3, CCAID: 3, BudgetDataID: 3, BudgetType: "X-Account", CostCode: "X002", CreatedAt: Time.now)

# Created some sample Purchases
#Purchases.create(PurchaseID: 1, RequestorID: 101, CCAID: 1, ApprovalStepID: 1, SupplierID: 1, BudgetID: 1, BriefDescription: "Sample purchase", Purpose: "We need Sample Data", CreatedAt: Time.now)
#Purchases.create(PurchaseID: 2, RequestorID: 102, CCAID: 2, ApprovalStepID: 2, SupplierID: 2, BudgetID: 2, BriefDescription: "Another purchase", Purpose: "Testing purposes", CreatedAt: Time.now)
#Purchases.create(PurchaseID: 3, RequestorID: 103, CCAID: 3, ApprovalStepID: 3, SupplierID: 3, BudgetID: 3, BriefDescription: "Third purchase", Purpose: "Development work", CreatedAt: Time.now)

