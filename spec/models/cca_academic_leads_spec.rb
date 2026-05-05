# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Cca#academic_leads', type: :model do
  let(:cca) { create(:cca) }
  let(:lead_role)    { TeamRole.find_or_create_by!(role_type: RoleTypeAcademic::ACADEMIC_LEAD, role_name: 'Academic Lead') }
  let(:student_role) { TeamRole.find_or_create_by!(role_type: RoleTypeAcademic::STUDENT, role_name: 'Member') }

  it 'returns users with an active ACADEMIC_LEAD role' do
    lead   = create(:user, user_type: UserType::ACADEMIC)
    member = create(:user, user_type: UserType::ACADEMIC)
    AcademicAccess.create!(user: lead,   cca: cca, team_role: lead_role,    assigned_by: lead)
    AcademicAccess.create!(user: member, cca: cca, team_role: student_role, assigned_by: member)

    expect(cca.academic_leads).to contain_exactly(lead)
  end

  it 'excludes revoked academic accesses' do
    former_lead = create(:user, user_type: UserType::ACADEMIC)
    AcademicAccess.create!(
      user: former_lead, cca: cca, team_role: lead_role,
      assigned_by: former_lead, revoked_at: 1.day.ago
    )
    expect(cca.academic_leads).to be_empty
  end

  it 'returns empty when no leads have been assigned' do
    expect(cca.academic_leads).to be_empty
  end
end
