# frozen_string_literal: true

require 'rails_helper'

describe 'Data Export', :type => :feature do
  # Create users
  let(:default_user) { create(:user) }
  let(:mee_staff) { create(:user, :cca_technician, user_type: UserType::STAFF) }
  let(:global_manager) { create(:user, :global_manager, user_type: UserType::STAFF) }
  let(:sys_admin) { create(:user, :system_admin, user_type: UserType::STAFF) }


  describe 'Suppliers Export' do
    let(:path) { '/suppliers' }

    context 'when logged in as MEE staff' do
      before do
        login_as mee_staff, scope: :user
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as global manager' do
      before do
        login_as global_manager
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as system administrator' do
      before do
        login_as sys_admin
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end
  end

  describe 'Global Purchases Export' do
    let(:path) { '/items' }

    context 'when logged in as MEE staff' do
      before do
        login_as mee_staff, scope: :user
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as global manager' do
      before do
        login_as global_manager
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as system administrator' do
      before do
        login_as sys_admin
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end
  end

  describe 'CCA Export' do
    let(:path) { '/ccas/overview' }

    before do
      Cca.create(
        title: 'Computer Science', description: 'Department of Computer Science',
        risk_assessment_url: 'http://example.com/risk_assessment_cs.pdf'
      )
    end

    context 'when logged in as MEE staff' do
      before do
        login_as mee_staff, scope: :user
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as global manager' do
      before do
        login_as global_manager
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as system administrator' do
      before do
        login_as sys_admin
      end

      specify 'serves the exported data when you press the download button' do
        visit path
        click_link id: 'export-btn'
        expect(page.response_headers['Content-Type']).to eq(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet; charset=utf-8'
        )
        expect(page.response_headers['Content-Disposition']).to match(/^attachment/)
      end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end
  end
end
