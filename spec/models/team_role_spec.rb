# frozen_string_literal: true

# == Schema Information
#
# Table name: team_roles
#
#  id           :bigint           not null, primary key
#  discarded_at :datetime
#  role_name    :string           not null
#  role_type    :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
require 'rails_helper'

RSpec.describe TeamRole do
  it 'creates a team role' do
    role = described_class.create!(role_name: 'test_role', role_type: RoleTypeAcademic::CUSTOM)
    expect(role).to be_persisted
  end

  describe 'role_type inclusion validation' do
    it 'accepts a value in RoleTypeAcademic::VALUES' do
      role = TeamRole.new(role_name: 'Test Lead', role_type: RoleTypeAcademic::PROJECT_LEAD)
      expect(role).to be_valid
    end

    it 'rejects a role_type that is not in RoleTypeAcademic::VALUES' do
      role = TeamRole.new(role_name: 'Bogus Role', role_type: 'definitely_not_a_real_role_type')
      expect(role).not_to be_valid
      expect(role.errors[:role_type]).to include('is not included in the list')
    end
  end
end
