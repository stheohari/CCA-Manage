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
FactoryBot.define do
  factory :staff_access do
    user
    role { 'safety_coordinator' }
  end
end
