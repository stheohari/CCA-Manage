# frozen_string_literal: true

require 'rails_helper'
require 'axe-rspec'

# Automated WCAG 2.1 A/AA checks over the pages the accessibility batches
# fixed. Runs the real axe-core engine in a headless browser.
#
# Chartkick canvases are excluded: they're a third-party widget we can't
# make accessible directly, and each chart has an adjacent visually-hidden
# data table as its text alternative (WCAG 1.1.1), the correct technique.
# Excluding the canvas avoids a known false positive, not a real failure.
describe 'Accessibility (axe-core, WCAG 2.1 AA)', js: true do
  def axe_aa
    be_axe_clean
      .according_to(:wcag2a, :wcag2aa, :wcag21a, :wcag21aa)
      .excluding('[id^="chart-"]')
  end

  # Finance-trained student (REQ-26) so the purchase form is reachable.
  def finance_trained_student
    user = create(:user)
    cca  = create(:cca)
    AcademicAccess.create!(user_id: user.id, cca_id: cca.id,
                           team_role_id: create(:team_role).id,
                           assigned_by_id: user.id)
    create(:budget, cca: cca)
    fin = TrainingModule.find_or_create_by!(title: 'Finance',
                                            training_type: TrainingType::FINANCE,
                                            description: 'Finance training')
    AssignedTraining.create!(user: user, training_module: fin,
                             creator: user, marker: user,
                             completed_at: Time.current)
    user
  end

  it 'login page is axe-clean' do
    visit '/'
    expect(page).to axe_aa
  end

  it 'accessibility statement is axe-clean' do
    visit accessibility_path
    expect(page).to axe_aa
  end

  it 'staff dashboard is axe-clean' do
    login_as create(:user, :finance_coordinator), scope: :user
    visit root_path
    expect(page).to axe_aa
  end

  it 'pending requests list is axe-clean' do
    login_as create(:user, :finance_coordinator), scope: :user
    visit '/purchases/pending'
    expect(page).to axe_aa
  end

  it 'suppliers index is axe-clean' do
    login_as create(:user, :finance_coordinator), scope: :user
    visit suppliers_path
    expect(page).to axe_aa
  end

  it 'CCAs index is axe-clean' do
    login_as create(:user, :finance_coordinator), scope: :user
    visit ccas_path
    expect(page).to axe_aa
  end

  it 'purchase form is axe-clean' do
    login_as finance_trained_student, scope: :user
    visit new_purchase_path
    expect(page).to axe_aa
  end

  it 'an open remote modal is axe-clean' do
    login_as create(:user, :finance_coordinator), scope: :user
    visit suppliers_path
    find("a[href='#{new_supplier_path}']", match: :first).click
    expect(page).to have_css('#turbo-modal.show', wait: 5)
    expect(page).to axe_aa
  end
end