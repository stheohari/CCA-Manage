# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Purchase access control', type: :feature do
  describe 'unauthenticated users' do
    specify 'visiting /purchases redirects to the sign-in page' do
      visit '/purchases'
      expect(page).to have_current_path('/users/sign_in', ignore_query: true)
    end

    specify 'visiting /purchases/new redirects to the sign-in page' do
      visit '/purchases/new'
      expect(page).to have_current_path('/users/sign_in', ignore_query: true)
    end
  end

  describe 'student CCA scoping on the pending requests list' do
    let!(:cca_setup_a) { setup_cca_with_budget_and_supplier(title: 'Formula Student') }
    let!(:cca_setup_b) { setup_cca_with_budget_and_supplier(title: 'Robotics Club') }
    let!(:student_a) { create_finance_trained_student(cca: cca_setup_a[:cca]) }
    let!(:student_b) { create_finance_trained_student(cca: cca_setup_b[:cca]) }

    let!(:purchase_a) do
      create_submitted_purchase(
        student: student_a, cca: cca_setup_a[:cca],
        budget:  cca_setup_a[:budget], supplier: cca_setup_a[:supplier],
        brief_description: 'Drone parts for Formula Student'
      )
    end
    let!(:purchase_b) do
      create_submitted_purchase(
        student: student_b, cca: cca_setup_b[:cca],
        budget:  cca_setup_b[:budget], supplier: cca_setup_b[:supplier],
        brief_description: 'Servo motors for Robotics Club'
      )
    end

    # PurchasesController#pending filters by requestor_id for students,
    # so student_a only sees their own submissions. This is the real
    # list page for students; /purchases (index) has no view template.
    specify 'a student only sees their own purchases on the pending page' do
      login_as student_a, scope: :user
      visit '/purchases/pending'

      expect(page).to have_content('Drone parts for Formula Student')
      expect(page).not_to have_content('Servo motors for Robotics Club')
    end

    # PurchasesController#show now calls authorize!, and the global
    # rescue_from CanCan::AccessDenied in ApplicationController
    # redirects to root_path with a flash alert instead of 500.
    specify 'a student cannot view a purchase from another CCA via direct URL' do
      login_as student_a, scope: :user
      visit "/purchases/#{purchase_b.id}"
      expect(page).to have_current_path("/dashboard/#{student_a.user_type}", ignore_query: true)

      expect(page).to have_content('You are not authorised to perform that action.')
    end
  end

  describe 'students cannot act on safety or finance review pages' do
    let!(:cca_setup)     { setup_cca_with_budget_and_supplier }
    let!(:student) { create_finance_trained_student(cca: cca_setup[:cca]) }

    specify 'a student sees no Approve/Decline buttons on their own purchase under review' do
      purchase = create_submitted_purchase(
        student: student, cca: cca_setup[:cca],
        budget:  cca_setup[:budget], supplier: cca_setup[:supplier]
      )

      login_as student, scope: :user
      visit "/purchases/#{purchase.id}"

      expect(page).not_to have_button('Approve')
      expect(page).not_to have_button('Decline')
      expect(page).not_to have_button('Request More Info')
      expect(page).not_to have_button('Mark as Ordered')
    end

    # With the narrowed rescue in approve, CanCan::AccessDenied is no
    # longer swallowed. It bubbles to the global rescue_from which
    # redirects to root_path. Either way the purchase must not advance.
    specify 'a student who PATCHes the approve action cannot advance the purchase' do
      purchase = create_submitted_purchase(
        student: student, cca: cca_setup[:cca],
        budget:  cca_setup[:budget], supplier: cca_setup[:supplier]
      )

      login_as student, scope: :user
      page.driver.submit(:patch, approve_purchase_path(purchase), {})

      expect(purchase.reload.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
    end
  end
end
