# == Schema Information
#
# Table name: staff_accesses
#
#  revoked_at :datetime
#  role       :string           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null, primary key
#
# Indexes
#
#  index_staff_accesses_on_revoked_at  (revoked_at)
#  index_staff_accesses_on_role        (role)
#  index_staff_accesses_on_user_id     (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
require 'rails_helper'

RSpec.describe StaffAccess, type: :model do


  it 'creates a single staff access' do
    user = User.create!(
      email: "b@sheffield.ac.uk", first_name: "Bob",
      surname: "Smith", user_type: "staff",#
      username: "aca24bs"
    )
    count = StaffAccess.count
    staffAccess = StaffAccess.create!(role: "admin_team", revoked_at: nil, created_at: Time.current, updated_at: Time.current, user_id: user.id)
      expect(StaffAccess.count).to eq(count + 1)
  end

  it 'creates a staff access and modifies it to make sure tracking history works' do
    user = User.create!(
      email: "b@sheffield.ac.uk", first_name: "Bob",
      surname: "Smith", user_type: "staff",#
      username: "aca24bs"
    )
    count = StaffAccess.count
    staffAccess = StaffAccess.create!(role: "admin_team", revoked_at: nil, user_id: user.id)
    staffAccess.update!(role: "finance_team")
    expect(StaffAccess.count).to eq(count + 1)
  end
end
