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
  include TrackableHistory
  scope :revoked, -> { where.not(revoked_at: nil) }
  scope :active, -> { where(revoked_at: nil) }

  def destroy
    update_columns(revoked_at: Time.current)
  end

  def destroy!
    update_columns(revoked_at: Time.current)
  end

  belongs_to :user
end
