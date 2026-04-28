# frozen_string_literal: true

require 'rails_helper'

# These specs drive the reviewer actions via direct PATCH rather than
# through the show page UI. The show page's action panel is not
# rendering its review forms at the moment (separate view issue), but
# the controller, authorisation, state machine, and flash are still
# worth covering end to end.
RSpec.describe 'Reviewer actions on a purchase', type: :feature do
  let!(:cca_setup)     { setup_cca_with_budget_and_supplier }
  let!(:student) { create_finance_trained_student(cca: cca_setup[:cca]) }
  let!(:safety)  { create(:user, :safety_team) }
  let!(:finance) { create(:user, :finance_team) }

  specify 'safety can decline a purchase with a reason' do
    purchase = create_submitted_purchase(
      student: student, cca: cca_setup[:cca],
      budget:  cca_setup[:budget], supplier: cca_setup[:supplier]
    )

    login_as safety, scope: :user
    page.driver.submit(
      :patch,
      decline_purchase_path(purchase),
      { comment: 'Risk assessment does not cover lithium batteries.' }
    )

    expect(page).to have_content('Purchase request declined.')
    purchase.reload
    expect(purchase.declined?).to be true
    expect(purchase.current_step.comment)
      .to eq('Risk assessment does not cover lithium batteries.')
  end

  specify 'decline requires a comment' do
    purchase = create_submitted_purchase(
      student: student, cca: cca_setup[:cca],
      budget:  cca_setup[:budget], supplier: cca_setup[:supplier]
    )

    login_as safety, scope: :user
    page.driver.submit(
      :patch,
      decline_purchase_path(purchase),
      { comment: '' }
    )

    expect(page).to have_content('A comment is required when declining a request.')
    expect(purchase.reload.declined?).to be false
  end

  specify 'finance can request more information' do
    purchase = create_submitted_purchase(
      student: student, cca: cca_setup[:cca],
      budget:  cca_setup[:budget], supplier: cca_setup[:supplier]
    )
    purchase.transition_to!(
      next_stage: Stage::MEE_FINANCE_REVIEW,
      reviewer:   create(:user, :safety_team),
      action:     ReviewerAction::APPROVE
    )
    expect(purchase.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)

    login_as finance, scope: :user
    page.driver.submit(
      :patch,
      request_more_info_purchase_path(purchase),
      { comment: 'Please provide a supplier quote.' }
    )

    expect(page).to have_content('More information requested from the student.')
    expect(purchase.reload.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
    expect(purchase.current_step).to be_pending
  end
end