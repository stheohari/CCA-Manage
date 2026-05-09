# frozen_string_literal: true

# Shared helpers for feature specs.
# Keeps the noisy multi-model setup (CCA + budget + supplier +
# student-with-training + AcademicAccess) in one place so each spec
# can focus on what it is actually testing.
module FeatureHelpers
  # Creates a student with an AcademicAccess to +cca+ and a completed
  # Finance training module. This is the minimum setup needed for a
  # student to be allowed to create purchase requests (Ability check:
  # `can :create, Purchase, cca_id: cca_ids` when finance_trained?).
  def create_finance_trained_student(cca:, username: nil)
    student = create(
      :user,
      user_type: UserType::ACADEMIC,
      username:  username || "stu#{SecureRandom.hex(3)}"
    )

    student_role = TeamRole.find_or_create_by!(
      role_name: 'Member',
      role_type: RoleTypeAcademic::STUDENT
    )

    AcademicAccess.create!(
      user:           student,
      cca:            cca,
      team_role:      student_role,
      assigned_by_id: student.id
    )

    finance_module = TrainingModule.find_or_create_by!(training_type: TrainingType::FINANCE) do |m|
      m.description = 'Finance training module (test fixture)'
      m.title = 'Finance'
    end
    create(
      :assigned_training, :completed,
      user:            student,
      training_module: finance_module
    )

    student
  end

  # Quick factory of the three records a purchase request needs:
  # a CCA, a budget linked to that CCA, and a trusted supplier.
  def setup_cca_with_budget_and_supplier(title: 'Formula Student')
    cca      = create(:cca, title: title)
    budget   = create(:budget, cca: cca, budget_type: BudgetType::COST_CENTRE)
    supplier = Supplier.find_or_create_by!(supplier_code: 'RS-001') do |s|
      s.supplier_name = 'RS Components'
      s.trusted       = true
    end
    { cca: cca, budget: budget, supplier: supplier }
  end

  # Creates a Purchase + one Item + submits it (so current_stage ==
  # MEE_SAFETY_REVIEW). Used by specs that want to exercise the review
  # workflow without going through the full HAML form each time.
  def create_submitted_purchase(student:, cca:, budget:, supplier:,
                                brief_description: 'Test purchase')
    purchase = Purchase.create!(
      brief_description: brief_description,
      purpose:           'Testing the workflow',
      cca:               cca,
      requestor:         student,
      budget:            budget,
      supplier:          supplier
    )
    purchase.items.create!(
      description:  'Raspberry Pi 5 8GB',
      product_code: 'PI5-8GB',
      product_url:  'https://rs-online.com/pi5',
      quantity:     1,
      unit_cost:    68.50,
      vat_included: true,
      is_original_purchase: true,
    )
    purchase.submit!(user: student)
    purchase
  end
end

RSpec.configure do |config|
  config.include FeatureHelpers, type: :feature
end