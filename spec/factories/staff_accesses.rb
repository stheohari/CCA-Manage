# == Schema Information
#
# Table name: staff_accesses
#
#  id         :bigint           not null, primary key
#  revoked_at :datetime
#  role       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint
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
FactoryBot.define do
  factory :staff_access do
    user_id { association(:user).id }
    role { 'safety_coordinator' }
  end
end
