# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Audit Trail Feature UI', type: :feature, js: true do
  let(:admin) { create(:user, :system_admin) }

  before do
    create(:audit_log, description: 'Created a CCA', actor_name: 'Admin', occurred_at: 2.days.ago, associated: { 'primary' => { 'cca' => 'CCA 1' } }, data: {}, effects: { 'cca' => '1' })
    create(:audit_log, description: 'Updated a Supplier', actor_name: 'Finance Team', occurred_at: 1.day.ago, associated: { 'primary' => { 'supplier' => 'Supplier 1' }, 'user' => 'Finance Team' }, data: { 'description' => { 'from' => 'Old', 'to' => 'New' } }, effects: { 'supplier' => 1 })
    create(:audit_log, description: 'Deleted a Request', actor_name: 'Safety Team', occurred_at: 1.hour.ago, associated: { 'primary' => { 'purchase' => 'Request 1' } }, data: {}, effects: { 'purchase' => 1 })
  end

  context 'when interacting with the timeline presets' do
    before do
      login_as(admin, scope: :user)
      visit '/audit_trail'
    end

    it 'filters by past day correctly' do
      expect(page).to have_content('Created a CCA')
      expect(page).to have_content('Deleted a Request')
      
      click_button('Past Day')
      expect(page).to have_content('Deleted a Request')
      expect(page).not_to have_content('Created a CCA')
    end

    it 'filters by past month correctly' do
      click_button('Past Month')
      expect(page).to have_content('Created a CCA')
      expect(page).to have_content('Updated a Supplier')
      expect(page).to have_content('Deleted a Request')
    end
  end

  context 'when interacting with the trace functionality' do
    before do
      login_as(admin, scope: :user)
      visit '/audit_trail'
    end

    it 'filters logs associated with the traced effect' do
      expect(page).to have_content('Created a CCA')
      expect(page).to have_content('Deleted a Request')

      row = find('tr', text: 'Created a CCA')
      within(row) do
        find('.trace-btn').click
      end

      expect(page).to have_content('Created a CCA')
      expect(page).not_to have_content('Deleted a Request')
      expect(page).not_to have_content('Updated a Supplier')
    end
  end

  context 'when hovering over details' do
    before do
      login_as(admin, scope: :user)
      visit '/audit_trail'
    end

    it 'shows the hover details box' do
      row = find('tr', text: 'Updated a Supplier')
      
      within(row) do
        hover_btn = find('.custom-hover-button')
        floating_box = find('.custom-floating-box', visible: false)
        
        expect(floating_box).not_to be_visible
        hover_btn.hover
        
        expect(page).to have_content('From:')
        expect(page).to have_content('Old')
        expect(page).to have_content('To:')
        expect(page).to have_content('New')
      end
    end
  end
  
  context 'when checking default filters' do
    before do
      login_as(admin, scope: :user)
      visit '/audit_trail'
    end

    it 'properly loads the table with all necessary matching data' do
      expect(page).to have_selector('table.audit-table tbody tr', minimum: 3)
      expect(page).to have_content('Admin')
      expect(page).to have_content('Finance Team')
      expect(page).to have_content('Safety Team')
    end
  end

  context 'when interacting with contextual filters' do
    before do
      login_as(admin, scope: :user)
      visit '/audit_trail'
    end

    it 'ensures that applying a filter updates the timeline chart accordingly' do
      find('button.dropdown-toggle', text: 'Context', match: :first).click
      
      find('label[for="split-with_secondary_associated-user"], label[for="merged-with_secondary_associated-user"]').click
      
      expect(page).to have_css('#chart-updater-element')
      
      updater_div = find('#chart-updater-element')
      data_json = updater_div['data-chart-updater-data-value']
      
      parsed_data = JSON.parse(data_json)
      expect(parsed_data).not_to be_empty
      

      expect(parsed_data.size).to eq(1)
    end
  end
end
