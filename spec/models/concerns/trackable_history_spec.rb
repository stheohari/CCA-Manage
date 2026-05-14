# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TrackableHistory do
  describe 'archived_at on snapshot rows' do
    let(:admin) { create(:user, user_type: UserType::STAFF) }
    let(:target) { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca) { create(:cca) }
    let(:role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end
    let(:role_lead) do
      TeamRole.find_or_create_by!(role_name: 'Project Lead', role_type: RoleTypeAcademic::PROJECT_LEAD)
    end

    it 'stamps archived_at on the snapshot when a TrackableHistory row updates' do
      live = AcademicAccess.create!(user: target, cca: cca, team_role: role_student, assigned_by: admin)
      live.update_columns(created_at: 30.days.ago, updated_at: 30.days.ago)

      before_update = Time.current
      live.update!(team_role: role_lead)

      snapshot = AcademicAccess.where(user_id: target.id, archived_at: nil).first
      archive  = AcademicAccess.where(user_id: target.id).where.not(archived_at: nil).first

      expect(snapshot).to be_present
      expect(archive).to be_present
      expect(archive.archived_at).to be_within(5.seconds).of(before_update)
      expect(archive.created_at).to be_within(1.second).of(30.days.ago)
    end

    it 'updating archived_at on an existing row does not trigger a fresh archive' do
      live = AcademicAccess.create!(user: target, cca: cca, team_role: role_student, assigned_by: admin)

      expect {
        live.update!(archived_at: Time.current)
      }.not_to change(AcademicAccess, :count)
    end
  end
end
