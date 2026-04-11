# frozen_string_literal: true

require 'rails_helper'

# SmarterCSV 1.16.1 C extension crashes on the CI server (x86_64 Linux)
# with an illegal instruction in rb_new_parse_context. Tests run fine locally.
# Skip on CI until the gem is updated or the CI environment is fixed.
describe 'Uploading CSV files', skip: ENV['CI'].present? ? 'SmarterCSV C extension crash on CI' : false do
  before do
    # TODO: this will need updating once permissions are fully implemented.
    user = create(:user, :finance_coordinator, username: 'acb23ob')
    login_as user, scope: :user
  end

  # === VALID ===
  specify 'I can upload a CSV file' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/normal.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.success')
  end

  # === WEIRD BUT VALID VARIATIONS ===
  specify 'I can upload a massive CSV file' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/weird_valid/hundred_thousand_suppliers.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.success')
  end

  specify 'I can upload a CSV file with duplicates' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/weird_valid/duplicates.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.success')
  end

  # === MISSING DATA IN COLUMNS ===
  specify 'I can upload a CSV file where some columns have missing supplier codes' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/missing_data/missing_codes.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content 'File uploaded successfully, 5 added, 5 skipped.'
  end

  specify 'I can upload a CSV file where some columns have missing supplier names' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/missing_data/missing_names.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content 'File uploaded successfully, 5 added, 5 skipped.'
  end

  specify 'I can upload a CSV file where some columns have missing trust values' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/missing_data/missing_trust.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.success')
  end

  # === MISSING COLUMNS ===
  specify 'I can upload a CSV file with no code column without it breaking' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/missing_columns/no_code.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content 'File uploaded successfully, 0 added, 10 skipped.'
  end

  specify 'I can upload a CSV file with no name column without it breaking' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/missing_columns/no_name.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content 'File uploaded successfully, 0 added, 10 skipped.'
  end

  specify 'I can upload a CSV file with no trust column' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/missing_columns/no_trusted.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.success')
  end

  # === BROKEN FILES ===
  specify 'I can upload a CSV file with missing headers, without breaking everything' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/broken/no_headers.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content 'File uploaded successfully, 0 added, 9 skipped.'
  end

  specify 'I can upload a CSV file with SQL commands, without breaking everything' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/broken/sql.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.success')
  end

  specify 'I can upload a CSV file with blank lines without it breaking' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/broken/blank_lines.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.success')
  end

  specify 'I can upload an empty CSV file without it breaking' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/broken/empty.csv'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.empty-file')
  end

  specify 'I can upload a non-CSV file without it breaking' do
    visit '/suppliers'
    click_on 'Upload'
    attach_file(
      'upload_document',
      File.absolute_path('./spec/features/testfiles/broken/file'),
      visible: false
    )
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.invalid-extension')
  end

  # === NO FILE ATTACHED ===
  specify 'I can submit the upload form with no file attached' do
    visit '/suppliers'
    click_on 'Upload'
    click_on 'Upload File'
    expect(page).to have_content I18n.t('upload.must-select-file')
  end
end
