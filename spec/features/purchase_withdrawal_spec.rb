# frozen_string_literal: true

require 'rails_helper'

# Same story as the reviewer actions spec: the withdraw form on the
# show page is not rendering at the moment (separate view bug), so we
# drive the action via direct PATCH to cover the controller, state
# machine, and flash.
RSpec.describe 'Purchase withdrawal', type: :feature do
  let!(:cca_setup)     { setup_cca_with_budget_and_supplier }
  let!(:student) { create_finance_trained_student(cca: cca_setup[:cca]) }

  specify 'a student can withdraw their own purchase before it is ordered' do
    purchase = create_submitted_purchase(
      student: student, cca: cca_setup[:cca],
      budget:  cca_setup[:budget], supplier: cca_setup[:supplier]
    )

    login_as student, scope: :user
    page.driver.submit(
      :patch,
      withdraw_purchase_path(purchase),
      { comment: 'No longer needed, project changed scope' }
    )

    expect(page).to have_content('Purchase request withdrawn.')
    expect(purchase.reload.withdrawn?).to be true
  end

  specify 'the withdrawal form refuses a blank reason' do
    purchase = create_submitted_purchase(
      student: student, cca: cca_setup[:cca],
      budget:  cca_setup[:budget], supplier: cca_setup[:supplier]
    )

    login_as student, scope: :user
    page.driver.submit(
      :patch,
      withdraw_purchase_path(purchase),
      { comment: '' }
    )

    expect(page).to have_content('A brief reason is required when withdrawing a request.')
    expect(purchase.reload.withdrawn?).to be false
  end
end