# frozen_string_literal: true

require 'rails_helper'

describe 'Data Export', :type => :feature do
  # Create users
  let(:default_user) { create(:user) }
  let(:mee_staff) { create(:user, :cca_technician, user_type: UserType::STAFF) }
  let(:global_manager) { create(:user, :global_manager, user_type: UserType::STAFF) }
  let(:sys_admin) { create(:user, :system_admin, user_type: UserType::STAFF) }

  # Create a CCA
  let(:cca)       { create(:cca, title: 'Formula Student') }

  describe 'Suppliers Export' do
    let(:path) { '/suppliers' }

    context 'when logged in as MEE staff' do
      before do
        login_as mee_staff, scope: :user
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_link id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as global manager' do
      before do
        login_as global_manager
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_on id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as system administrator' do
      before do
        login_as sys_admin
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_on id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    # TODO: fix
    # context 'when not logged in as MEE staff, global manager or sysadmin' do
    #   before do
    #     login_as default_user
    #   end
    #
    #   specify "doesn't let you export data" do
    #     visit path
    #     expect(page).to have_no_css('#export-btn')
    #     click_on id: 'export-btn'
    #   end
    #
    #   specify "doesn't show the download button" do
    #     visit path
    #     expect(page).to have_no_css('#export-btn')
    #   end
    # end
  end

  describe 'Global Purchases Export' do
    let(:path) { '/items' }

    context 'when logged in as MEE staff' do
      before do
        login_as mee_staff, scope: :user
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_link id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as global manager' do
      before do
        login_as global_manager
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_on id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as system administrator' do
      before do
        login_as sys_admin
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_on id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    # TODO: fix
    # context 'when not logged in as MEE staff, global manager or sysadmin' do
    #   before do
    #     login_as default_user
    #   end
    #
    #   specify "doesn't let you export data" do
    #     visit path
    #     expect(page).to have_no_css('#export-btn')
    #     click_on id: 'export-btn'
    #   end
    #
    #   specify "doesn't show the download button" do
    #     visit path
    #     expect(page).to have_no_css('#export-btn')
    #   end
    # end
  end

  describe 'CCA Export' do
    let(:path) { '/ccas/overview' }

    context 'when logged in as MEE staff' do
      before do
        login_as mee_staff, scope: :user
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_link id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as global manager' do
      before do
        login_as global_manager
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_on id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    context 'when logged in as system administrator' do
      before do
        login_as sys_admin
      end

      # TODO: fix
      # specify 'lets you export data' do
      #   visit path
      #   expect(page).to have_css('#export-btn')
      #   click_on id: 'export-btn'
      #   wait_for_download
      #   expect(downloads.length).to eq(1)
      #   expect(download).to match(/.*\.xlsx/)
      # end

      specify 'shows the download button' do
        visit path
        expect(page).to have_css('#export-btn')
      end
    end

    # TODO: fix
    # context 'when not logged in as MEE staff, global manager or sysadmin' do
    #   before do
    #     login_as default_user
    #   end
    #
    #   specify "doesn't let you export data" do
    #     visit path
    #     expect(page).to have_no_css('#export-btn')
    #     click_on id: 'export-btn'
    #   end
    #
    #   specify "doesn't show the download button" do
    #     visit path
    #     expect(page).to have_no_css('#export-btn')
    #   end
    # end
  end

  # Helper methods to keep the test clean
  def wait_for_download(timeout = 5)
    Timeout.timeout(timeout) do
      sleep 0.1 until Dir.glob(DOWNLOAD_PATH.join('*')).any? { |f| !f.end_with?('.crdownload') }
    end
  rescue Timeout::Error
    flunk "File was not downloaded within #{timeout} seconds"
  end

  def downloaded_file_name
    File.basename(Dir.glob(DOWNLOAD_PATH.join('*')).first)
  end

  def download_content
    File.read(Dir.glob(DOWNLOAD_PATH.join('*')).first)
  end
end