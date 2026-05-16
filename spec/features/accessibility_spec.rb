# frozen_string_literal: true

require 'rails_helper'
require 'axe-rspec'

# Automated WCAG 2.1 A/AA checks.
describe 'Accessibility (axe-core, WCAG 2.1 AA)', js: true do
  def axe_aa
    be_axe_clean.according_to(:wcag2a, :wcag2aa, :wcag21a, :wcag21aa)
  end

  it 'login page is axe-clean' do
    skip 'enable after headings + contrast'
    visit '/'
    expect(page).to axe_aa
  end

  it 'student dashboard is axe-clean' do
    skip 'enable after'
    login_as create(:user, :finance_coordinator), scope: :user
    visit '/'
    expect(page).to axe_aa
  end

  it 'purchase form is axe-clean' do
    skip 'enable after (form errors/labels)'
    # TODO: auth as a finance-trained student
    visit new_purchase_path
    expect(page).to axe_aa
  end

  it 'purchase show page is axe-clean' do
    skip 'enable after modal + headings'
    expect(page).to axe_aa
  end

  it 'pending requests list is axe-clean' do
    skip 'enable after tables'
    expect(page).to axe_aa
  end

  it 'accessibility statement page is axe-clean' do
    skip 'enable after'
    visit accessibility_path
    expect(page).to axe_aa
  end
end