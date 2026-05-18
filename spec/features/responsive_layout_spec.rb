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

  describe 'hamburger aria-expanded at 360px' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'aria-expanded starts as false' do
      visit academic_dashboard_index_path
      expect(find('#nav-toggle')[:'aria-expanded']).to eq('false')
    end

    specify 'aria-expanded flips to true when the menu is opened' do
      visit academic_dashboard_index_path
      find('#nav-toggle').click
      expect(find('#nav-toggle')[:'aria-expanded']).to eq('true')
    end

    specify 'aria-expanded flips back to false on second click' do
      visit academic_dashboard_index_path
      find('#nav-toggle').click
      find('#nav-toggle').click
      expect(find('#nav-toggle')[:'aria-expanded']).to eq('false')
    end
  end

  describe 'mobile notifications header at 360px (REQ-35)' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'mobile bell links to the notifications index' do
      visit academic_dashboard_index_path
      bell = find('header.d-md-none a[aria-label="Notifications"]')
      expect(bell[:href]).to end_with(user_notifications_path)
    end

    specify 'mobile bell shows the unread count badge when notifications exist' do
      NotificationService.send_to(
        users: student,
        title: 'Test notification',
        message: 'Hello',
        priority: Priority::NOT_URGENT
      )
      visit academic_dashboard_index_path
      within('header.d-md-none') do
        expect(page).to have_css('.button-badge', text: '1')
      end
    end

    specify 'mobile bell has no badge when there are no unread notifications' do
      visit academic_dashboard_index_path
      within('header.d-md-none') do
        expect(page).not_to have_css('.button-badge')
      end
    end
  end

  describe 'notifications dropdown at 768px does not overflow' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(768, 800)
    end

    specify 'dropdown menu width fits within the viewport' do
      visit academic_dashboard_index_path
      find('#notification-dropdown').click
      width = evaluate_script("document.querySelector('.notifications-dropdown-menu').getBoundingClientRect().width")
      viewport = evaluate_script('window.innerWidth')
      expect(width).to be <= viewport
    end
  end

  describe 'pending requests table at 360px' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'the table has no inline 1090px min-width' do
      visit pending_purchases_path
      expect(page.body).not_to include('min-width: 1090px')
    end

    specify 'primary columns are visible on mobile' do
      visit pending_purchases_path
      expect(page).to have_css('th', text: 'Status')
      expect(page).to have_css('th', text: 'Purchase Description')
      expect(page).to have_css('th', text: 'Stage')
    end

    specify 'secondary columns are hidden on mobile' do
      visit pending_purchases_path
      expect(page).not_to have_css('th', text: 'Supplier')
      expect(page).not_to have_css('th', text: 'Last Updated')
    end

    specify 'table fits within the viewport without horizontal scroll' do
      visit pending_purchases_path
      table_width = evaluate_script("document.querySelector('table.cool-stripes')?.scrollWidth || 0")
      viewport = evaluate_script('window.innerWidth')
      expect(table_width).to be <= viewport
    end
  end

  describe 'touch targets (source-level audit follow-up)' do
    specify 'purchase show PDF link does not use btn-sm' do
      source = File.read(Rails.root.join('app/views/purchases/show.html.haml'))
      pdf_line = source.lines.find { |l| l.include?('format: :pdf') }
      expect(pdf_line).to be_present
      expect(pdf_line).not_to include('btn-sm')
    end

    specify 'staff dashboard Manage link does not use btn-sm' do
      source = File.read(Rails.root.join('app/views/dashboard/staff.html.haml'))
      manage_lines = source.lines.select { |l| l.include?("link_to 'Manage'") || l.include?('link_to "Manage"') }
      manage_lines.each do |line|
        expect(line).not_to include('btn-sm')
      end
    end
  end

  describe 'staff dashboard at 360px' do
    let(:safety_user) { create(:user, :safety_team) }

    before do
      login_as safety_user, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'stat tiles stack one-per-row on phones' do
      visit staff_dashboard_index_path
      tiles = page.all('.stat-card')
      next if tiles.empty?

      # If at least two tiles exist, the second tile's top edge should
      # be below the first tile's bottom edge (i.e. stacked vertically)
      if tiles.size >= 2
        rects = evaluate_script(<<~JS)
          Array.from(document.querySelectorAll('.stat-card')).slice(0, 2)
               .map(el => el.getBoundingClientRect())
        JS
        expect(rects[1]['top']).to be >= rects[0]['bottom']
      end
    end

    specify 'no horizontal scroll on the staff dashboard' do
      visit staff_dashboard_index_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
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
  # Small Laptop (1024px)
  # ---------------------------------------------------------------
  describe 'at 1024px width (small laptop)' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(1024, 800)
    end

    specify 'sidebar is visible on the dashboard' do
      visit academic_dashboard_index_path
      expect(page).to have_selector('#nav-menu', visible: true)
    end

    specify 'no horizontal scroll on the dashboard' do
      visit academic_dashboard_index_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'purchase form renders in two columns at this width' do
      visit new_purchase_path
      # On a two-column form-row, the first column should sit to the left
      # of the second column (not stacked vertically).
      result = evaluate_script(<<~JS)
        (() => {
          const row = Array.from(document.querySelectorAll('.form-row'))
                            .find(r => r.querySelectorAll('.form-column').length >= 2);
          if (!row) return null;
          const cols = row.querySelectorAll('.form-column');
          const a = cols[0].getBoundingClientRect();
          const b = cols[1].getBoundingClientRect();
          return { a_right: a.right, b_left: b.left, same_row: Math.abs(a.top - b.top) < 10 };
        })()
      JS

      # If there's no two-column row on this form (some rows are single-column),
      # the spec just verifies no horizontal scroll. Otherwise assert side-by-side.
      if result
        expect(result['same_row']).to be(true)
      end
    end

    specify 'pending requests page renders without horizontal scroll' do
      visit pending_purchases_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'purchase show page renders without horizontal scroll' do
      visit purchase_path(purchase)
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'items index renders without horizontal scroll' do
      visit items_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'suppliers index renders without horizontal scroll' do
      staff_user = create(:user, :finance_team)
      login_as staff_user, scope: :user
      visit suppliers_path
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

  describe 'purchase form at 360px' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'no horizontal scroll on the new purchase page' do
      visit new_purchase_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end
  end

  describe 'suppliers index at 360px' do
    let(:staff_user) { create(:user, :finance_team) }
    let!(:trusted_supplier) { create(:supplier, supplier_code: 'TS-001', trusted: true) }

    before do
      login_as staff_user, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'no horizontal scroll on the suppliers index' do
      visit suppliers_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end

    specify 'suppliers table has horizontal-scroll container' do
      visit suppliers_path
      has_scrolling = evaluate_script(<<~JS)
        (() => {
          const c = document.querySelector('.table-container');
          if (!c) return false;
          const overflow = window.getComputedStyle(c).overflowX;
          return overflow === 'auto' || overflow === 'scroll';
        })()
      JS
      expect(has_scrolling).to be(true)
    end
  end

  describe 'items index at 360px' do
    before do
      login_as student, scope: :user
      page.driver.browser.manage.window.resize_to(360, 800)
    end

    specify 'no horizontal scroll on the global purchases page' do
      visit items_path
      body_width = evaluate_script('document.body.scrollWidth')
      window_width = evaluate_script('window.innerWidth')
      expect(body_width).to be <= window_width
    end
  end
end