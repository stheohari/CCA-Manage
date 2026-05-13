# frozen_string_literal: true

# == Schema Information
#
# Table name: academic_accesses
#
#  id             :bigint           not null, primary key
#  archived_at    :datetime
#  revoked_at     :datetime
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint           not null
#  cca_id         :bigint           not null
#  team_role_id   :bigint           not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_academic_accesses_on_archived_at     (archived_at)
#  index_academic_accesses_on_assigned_by_id  (assigned_by_id)
#  index_academic_accesses_on_cca_id          (cca_id)
#  index_academic_accesses_on_revoked_at      (revoked_at)
#  index_academic_accesses_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (team_role_id => team_roles.id) ON DELETE => nullify
#  fk_rails_...  (user_id => users.id)
#
require 'rails_helper'

RSpec.describe AcademicAccess do
  it 'belongs to a user' do
    expect(described_class.reflect_on_association(:user).macro).to eq(:belongs_to)
  end

  it 'belongs to a cca' do
    expect(described_class.reflect_on_association(:cca).macro).to eq(:belongs_to)
  end

  it 'belongs to a team_role' do
    expect(described_class.reflect_on_association(:team_role).macro).to eq(:belongs_to)
  end

  it 'soft deletes with revoked_at' do
    user = create(:user)
    cca = create(:cca)
    team_role = TeamRole.create!(role_name: 'student', role_type: 'student')
    access = described_class.create!(user: user, cca: cca, team_role: team_role,
                                     assigned_by_id: user.id)
    access.destroy
    expect(access.reload.revoked_at).to be_present
  end
end
