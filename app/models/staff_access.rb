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
# frozen_string_literal: true

# Links a user to an MEE staff role. A user can have multiple staff roles.
# Roles are defined in the RoleMee enum (safety_team, finance_team, admin_team, etc.).
# Uses soft-revocation (revoked_at) rather than deletion to maintain history.
# Records who assigned the role (assigned_by_id) for auditing.

class StaffAccess < ApplicationRecord
  include TrackableHistory

  belongs_to :user
  belongs_to :assigned_by, class_name: 'User', optional: true

  validates :role, presence: true, inclusion: { in: RoleMee.values }

  scope :active,    -> { where(revoked_at: nil) }
  scope :discarded, -> { where.not(revoked_at: nil) }

  def self.ransackable_attributes(_auth_object = nil)
    %w[role]
  end

  def destroy
    update_columns(revoked_at: Time.current)
  end

  def destroy!
    update_columns(revoked_at: Time.current)
  end
end

