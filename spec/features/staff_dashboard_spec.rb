# frozen_string_literal: true

require 'rails_helper'

# Feature spec for the most data-rich staff role: finance.
# Walks through a finance reviewer logging in, landing on /dashboard/staff,
# and seeing the four widgets they care about.
RSpec.describe 'Staff dashboard (finance reviewer)', type: :feature do
  let!(:cca_setup) { setup_cca_with_budget_and_supplier(title: 'Formula Student') }
  let(:cca)        { cca_setup[:cca] }
  let(:budget)     { cca_setup[:budget] }
  let(:supplier)   { cca_setup[:supplier] }

  let(:student)      { create_finance_trained_student(cca: cca) }
  let(:safety_user)  { create(:user, :safety_team) }
  let(:finance_user) { create(:user, :finance_team, first_name: 'Sam') }

  before do
    # One purchase already at finance review (safety has approved).
    purchase = create_submitted_purchase(
      student: student, cca: cca, budget: budget, supplier: supplier,
      brief_description: 'Drone telemetry kit'
    )
    purchase.transition_to!(
      next_stage: Stage::MEE_FINANCE_REVIEW,
      reviewer: safety_user,
      action: ReviewerAction::APPROVE,
      comment: 'Safety OK'
    )

    login_as finance_user, scope: :user
  end

  specify 'finance reviewer lands on the staff dashboard from /' do
    visit '/'
    expect(page).to have_current_path('/dashboard/staff', ignore_query: true)
  end

  specify 'shows the section header and welcome line' do
    visit staff_dashboard_index_path
    expect(page).to have_content('Staff Dashboard')
    expect(page).to have_content('Welcome back, Sam.')
  end

  specify 'shows the pending finance reviews widget with the queued purchase' do
    visit staff_dashboard_index_path
    expect(page).to have_content('Pending Finance Reviews')
    expect(page).to have_content('Drone telemetry kit')
    expect(page).to have_content('Formula Student')
  end

  specify 'shows the budget warnings widget header' do
    visit staff_dashboard_index_path
    expect(page).to have_content('Budget Warnings')
  end

  specify 'shows the recent decisions widget' do
    visit staff_dashboard_index_path
    expect(page).to have_content('Your Recent Finance Decisions')
  end

  specify 'shows the unread notification count' do
    visit staff_dashboard_index_path
    expect(page).to have_content('Unread notifications')
  end

  specify 'a queued purchase row links to the purchase detail page' do
    visit staff_dashboard_index_path
    click_on 'Drone telemetry kit'
    expect(page).to have_current_path(purchase_path(Purchase.last), ignore_query: true)
  end
end