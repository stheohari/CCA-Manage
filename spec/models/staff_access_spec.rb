# frozen_string_literal: true
# == Schema Information
#
# Table name: staff_accesses
#
#  id             :bigint           not null, primary key
#  archived_at    :datetime
#  revoked_at     :datetime
#  role           :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint           not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_staff_accesses_on_archived_at     (archived_at)
#  index_staff_accesses_on_assigned_by_id  (assigned_by_id)
#  index_staff_accesses_on_revoked_at      (revoked_at)
#  index_staff_accesses_on_role            (role)
#  index_staff_accesses_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (user_id => users.id)
#
require 'rails_helper'

RSpec.describe StaffAccess do
  it 'creates a single staff access' do
    user = User.create!(
      email: 'b@sheffield.ac.uk', first_name: 'Bob',
      surname: 'Smith', user_type: 'staff',
      username: 'aca24bs'
    )
    count = described_class.count
    described_class.create!(role: RoleMee::ADMIN_TEAM, revoked_at: nil, user_id: user.id,
                            assigned_by_id: user.id)
    expect(described_class.count).to eq(count + 1)
  end

  it 'checks that the active scope works' do
    user = User.create!(
      email: 'b@sheffield.ac.uk', first_name: 'Bob',
      surname: 'Smith', user_type: 'staff',
      username: 'aca24bs'
    )
    staff_access = described_class.create!(role: RoleMee::ADMIN_TEAM, revoked_at: nil, user_id: user.id,
                                           assigned_by_id: user.id)
    staff_access.update!(role: RoleMee::FINANCE_TEAM)
    active_staff = described_class.active.where(user_id: user.id)
    expect(active_staff.count).to eq(1)
  end

  it 'checks that the discarded scope works' do
    user = User.create!(
      email: 'b@sheffield.ac.uk', first_name: 'Bob',
      surname: 'Smith', user_type: 'staff',
      username: 'aca24bs'
    )
    revoked = described_class.create!(role: RoleMee::ADMIN_TEAM, revoked_at: 1.day.ago,
                                      user_id: user.id, assigned_by_id: user.id)
    active  = described_class.create!(role: RoleMee::FINANCE_TEAM, revoked_at: nil,
                                      user_id: user.id, assigned_by_id: user.id)
    discarded_staff = described_class.discarded.where(user_id: user.id)
    expect(discarded_staff).to contain_exactly(revoked)
    expect(discarded_staff).not_to include(active)
  end
end
