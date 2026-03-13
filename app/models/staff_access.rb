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
class StaffAccess < ApplicationRecord
  self.primary_key = [:role, :user_id]

  belongs_to :user

  scope :active, -> { where(revoked_at: nil) }
end
