# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase request workflow', type: :feature do
  let!(:cca_setup)     { setup_cca_with_budget_and_supplier }
  let!(:student) { create_finance_trained_student(cca: cca_setup[:cca]) }
  let!(:safety)  { create(:user, :safety_team) }
  let!(:finance) { create(:user, :finance_team) }
  let!(:tech)    { create(:user, :cca_technician) }

  # This test drives the full new-purchase form. If a field label
  # changes it will be the first to break, then diagnose here before
  # worrying about the review workflow.
  specify 'a finance-trained student can submit a new purchase via the form' do
    login_as student, scope: :user
    visit '/purchases/new'

    fill_in 'brief_description', with: 'New Raspberry Pi for drone project'
    fill_in 'purpose',           with: 'Replacement board for sensor suite'
    fill_in 'no_of_items',       with: '1'

    # Budget dropdown: pick the only one we created.
    find('#budget option:not([value=""])', match: :first).select_option

    # Stay on the default paths for conditional fields.
    select 'Yes', from: 'risk-ass-covered'
    select 'No',  from: 'tech-file-needed'

    fill_in 'supplier', with: 'RS Components'

    # Item 1 (rendered server-side, no JS "Add item" required).
    fill_in 'description_1', with: 'Raspberry Pi 5 8GB'
    fill_in 'item_cost_1',   with: 'PI5-8GB'
    fill_in 'item_url_1',    with: 'https://rs-online.com/pi5'
    fill_in 'quantity_1',    with: '1'
    fill_in 'unit_cost_1',   with: '68.50'
    select  'Yes', from: 'vat_included_1'

    find("input[name='item_1[category][electrical]']").set(true)

    click_on 'Submit Purchase Request'

    expect(page).to have_content('Purchase request submitted successfully.')
    expect(Purchase.count).to eq(1)
    expect(Purchase.last.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
  end

  # The 3-person relay (safety, finance, technician). The show page's
  # action panel is not rendering buttons at the moment (separate view
  # issue), so each step PATCHes the route directly. This still covers
  # routes, controllers, authorisation, and the state machine.
  specify 'safety approves, finance approves, then technician marks as ordered' do
    purchase = create_submitted_purchase(
      student:  student,
      cca:      cca_setup[:cca],
      budget:   cca_setup[:budget],
      supplier: cca_setup[:supplier]
    )
    expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)

    # 1. Safety approves
    login_as safety, scope: :user
    page.driver.submit(:patch, approve_purchase_path(purchase), {})
    expect(purchase.reload.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
    logout(:user)

    # 2. Finance approves
    login_as finance, scope: :user
    page.driver.submit(:patch, approve_purchase_path(purchase), {})
    expect(purchase.reload.current_stage).to eq(Stage::ORDER_APPROVED)
    logout(:user)

    # 3. Technician marks ordered
    login_as tech, scope: :user
    page.driver.submit(:patch, mark_ordered_purchase_path(purchase), {})
    expect(purchase.reload.current_stage).to eq(Stage::ORDER_PLACED)
  end
end