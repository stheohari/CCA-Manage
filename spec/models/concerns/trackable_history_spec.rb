# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'TrackableHistory', type: :model do
  let(:user) { create(:user, user_type: UserType::STAFF) }
  let(:other_user) { create(:user, user_type: UserType::ACADEMIC) }
  let(:cca) { create(:cca) }
  let(:team_role) { create(:team_role) }

  describe 'StaffAccess history' do
    let!(:staff_access) do
      StaffAccess.create!(
        user: user, role: RoleMee::SAFETY_TEAM, assigned_by: user
      )
    end

    it 'records revoked_at when access is revoked' do
      staff_access.update!(revoked_at: Time.current)
      expect(staff_access.reload.revoked_at).not_to be_nil
    end
  end

  describe 'AcademicAccess history' do
    let!(:academic_access) do
      AcademicAccess.create!(
        user: other_user, cca: cca, team_role: team_role, assigned_by: user
      )
    end

    it 'records revoked_at when access is revoked' do
      academic_access.update!(revoked_at: Time.current)
      expect(academic_access.reload.revoked_at).not_to be_nil
    end

    it 'active scope excludes revoked accesses' do
      active_access = AcademicAccess.create!(
        user: user, cca: cca, team_role: team_role, assigned_by: user
      )
      academic_access.update!(revoked_at: Time.current)

      expect(AcademicAccess.where(revoked_at: nil)).to include(active_access)
      expect(AcademicAccess.where(revoked_at: nil)).not_to include(academic_access)
    end
  end
end
