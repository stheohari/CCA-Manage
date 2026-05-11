# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CcaImportHelper, type: :helper do
  describe '#process_cca_info' do
    let(:sheet) { instance_double('Roo::Sheet') }

    it 'returns nil when the resulting Cca is not persisted' do
      allow(sheet).to receive(:cell).with('A', 2).and_return(nil)
      allow(sheet).to receive(:cell).with('B', 2).and_return(nil)
      allow(sheet).to receive(:cell).with('C', 2).and_return(nil)

      expect(helper.send(:process_cca_info, sheet)).to be_nil
    end

    it 'returns the persisted Cca when all required fields are present' do
      allow(sheet).to receive(:cell).with('A', 2).and_return('Test CCA Title')
      allow(sheet).to receive(:cell).with('B', 2).and_return('A test CCA description')
      allow(sheet).to receive(:cell).with('C', 2).and_return('https://example.com/ra.pdf')

      result = helper.send(:process_cca_info, sheet)
      expect(result).to be_a(Cca)
      expect(result).to be_persisted
    end
  end

  describe '#process_members assigns AcademicAccess with the correct assigned_by_id' do
    let(:admin) { create(:user, user_type: UserType::STAFF) }
    let(:cca) { create(:cca) }
    let(:imported_user) { create(:user, user_type: UserType::ACADEMIC, email: 'imported@example.com') }
    let(:sheet_rows) do
      [
        { email: 'Member Email', role: 'Role' },
        { email: 'imported@example.com', role: 'Unknown Role Title' }
      ]
    end
    let(:sheet) { double('Roo::Sheet') }

    before do
      allow(helper).to receive(:current_user).and_return(admin)
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
      allow(User).to receive(:ldap_user_exists?).with('imported@example.com').and_return(true)
      allow(User).to receive(:create_new_user_from_ldap)
        .with('imported@example.com', UserType::ACADEMIC).and_return(imported_user)
      allow(sheet).to receive(:each).with(email: 'Member Email', role: 'Role') do |&block|
        sheet_rows.each { |row| block.call(row) }
      end
    end

    it 'creates an AcademicAccess with assigned_by_id = current_user.id (no typo)' do
      successes, _failures = helper.send(:process_members, sheet, cca.id)
      access = AcademicAccess.find_by(user_id: imported_user.id, cca_id: cca.id)
      expect(access).not_to be_nil
      expect(access.assigned_by_id).to eq(admin.id)
      expect(successes).to eq(1)
    end
  end
end