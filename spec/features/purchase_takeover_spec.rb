# frozen_string_literal: true

require 'rails_helper'

# Feature spec for REQ-22 takeover flow. Uses page.driver.submit to patch the
# action directly, matching the pattern in spec/features/purchase_review_actions_spec.rb
# (the show page's action panel forms aren't reliably interactable in non-JS specs).
RSpec.describe 'Purchase takeover (Finance Officer)', type: :feature do
  let!(:cca_setup) { setup_cca_with_budget_and_supplier(title: 'Formula Student') }
  let(:cca)        { cca_setup[:cca] }
  let(:budget)     { cca_setup[:budget] }
  let(:supplier)   { cca_setup[:supplier] }

  let(:original_student) { create_finance_trained_student(cca: cca, username: 'alice') }

  let(:finance_officer) do
    user = create(:user, user_type: UserType::ACADEMIC, username: 'bob')
    fo_role = TeamRole.find_or_create_by!(role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER)
    AcademicAccess.create!(user: user, cca: cca, team_role: fo_role, assigned_by: user)
    finance_module = TrainingModule.find_or_create_by!(training_type: TrainingType::FINANCE) do |m|
      m.title = 'Finance'
      m.description = 'Finance training module'
    end
    AssignedTraining.create!(
      user: user, training_module: finance_module,
      completed_at: Time.current, marker: user, creator: user
    )
    user
  end

  let!(:purchase) do
    create_submitted_purchase(
      student: original_student, cca: cca, budget: budget, supplier: supplier,
      brief_description: 'Drone telemetry kit'
    )
  end

  specify 'finance officer can take over and the original requestor is notified' do
    login_as finance_officer, scope: :user

    page.driver.submit(
      :patch,
      takeover_purchase_path(purchase),
      { comment: 'Original student is on annual leave for two weeks' }
    )

    expect(page).to have_content('Purchase request taken over')
    expect(purchase.reload.requestor_id).to eq(finance_officer.id)
    expect(purchase.reload.previous_requestor_id).to eq(original_student.id)

    notification = original_student.user_notifications.last.notification
    expect(notification.title).to eq('Purchase request taken over')
    expect(notification.message).to include('annual leave')
  end

  specify 'visiting the purchase show page after takeover surfaces the original requestor' do
    # :budget factory doesn't create a linked BudgetDatum, so the show
    # page's BudgetDatum.find(...) would crash. Wire one up here.
    datum = BudgetDatum.create!(budget: budget, value: 1000)
    budget.update!(budget_data_id: datum.id)

    purchase.takeover!(new_requestor: finance_officer, comment: 'test setup')

    login_as finance_officer, scope: :user
    visit purchase_path(purchase)

    expect(page).to have_content('Originally submitted by')
    expect(page).to have_content(original_student.username)
  end
end
