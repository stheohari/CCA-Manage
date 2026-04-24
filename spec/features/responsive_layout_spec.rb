# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Responsive layout', type: :feature, js: true do
  let(:cca_setup) { setup_cca_with_budget_and_supplier }
  let(:cca)       { cca_setup[:cca] }
  let(:budget)    { cca_setup[:budget] }
  let(:supplier)  { cca_setup[:supplier] }
  let(:student)   { create_finance_trained_student(cca: cca) }

  let(:safety_reviewer) do
    create(:user, :safety_coordinator, user_type: UserType::STAFF)
  end

  let(:purchase) do
    create_submitted_purchase(
      student: student, cca: cca, budget: budget, supplier: supplier
    )
  end

  before { purchase } # ensure purchase exists

  # ---------------------------------------------------------------
  # Mobile (360px) — sidebar should be collapsed, no horizontal scroll
  # ---------------------------------------------------------------
  describe 'at 360px width (mobile)' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'sidebar is collapsed on the dashboard' do
      visit academic_dashboard_index_path
      nav = find('#nav-menu', visible: :all)
      # On mobile the nav has max-height: 0 and overflow: hidden
      expect(nav).not_to be_visible
    end

    specify 'hamburger button is visible on the dashboard' do
      visit academic_dashboard_index_path
      expect(page).to have_selector('#nav-toggle', visible: true)
    end

    specify 'no horizontal scroll on the dashboard' do
      visit academic_dashboard_index_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'no horizontal scroll on the pending requests page' do
      visit pending_purchases_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'no horizontal scroll on the purchase show page' do
      visit purchase_path(purchase)
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'mobile header is visible' do
      visit academic_dashboard_index_path
      expect(page).to have_selector('header.d-md-none', visible: true)
    end
  end

  # ---------------------------------------------------------------
  # Tablet (768px) — sidebar should be visible, layout switches
  # ---------------------------------------------------------------
  describe 'at 768px width (tablet)' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(768, 1024)
    end

    specify 'sidebar is visible on the dashboard' do
      visit academic_dashboard_index_path
      expect(page).to have_selector('#nav-menu', visible: true)
    end

    specify 'hamburger button is not visible' do
      visit academic_dashboard_index_path
      expect(page).not_to have_selector('#nav-toggle', visible: true)
    end

    specify 'no horizontal scroll on the dashboard' do
      visit academic_dashboard_index_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end
  end

  # ---------------------------------------------------------------
  # Desktop (1920px)
  # ---------------------------------------------------------------
  describe 'at 1920px width (desktop)' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(1920, 1080)
    end

    specify 'sidebar is visible on the dashboard' do
      visit academic_dashboard_index_path
      expect(page).to have_selector('#nav-menu', visible: true)
    end

    specify 'main content is offset from sidebar' do
      visit academic_dashboard_index_path
      expect(page).to have_selector('#main-content.offset-main')
    end
  end
end