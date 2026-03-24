# == Schema Information
#
# Table name: academic_accesses
#
#  id             :bigint           not null
#  revoked_at     :datetime
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint           not null
#  cca_id         :bigint           not null, primary key
#  team_role_id   :bigint           not null
#  user_id        :bigint           not null, primary key
#
# Indexes
#
#  index_academic_accesses_on_assigned_by_id  (assigned_by_id)
#  index_academic_accesses_on_cca_id          (cca_id)
#  index_academic_accesses_on_revoked_at      (revoked_at)
#  index_academic_accesses_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (user_id => users.id)
#
class AcademicAccess < ApplicationRecord
  self.primary_key = [:user_id, :cca_id, :role_name_id]

  include TrackableHistory

  belongs_to :user
  belongs_to :cca
  belongs_to :team_role, foreign_key: :role_name_id, primary_key: :role_name, optional: true
  belongs_to :assigned_by, class_name: 'User', optional: true

  scope :active,    -> { where(revoked_at: nil) }
  scope :discarded, -> { where.not(revoked_at: nil) }

  def destroy
    update_columns(revoked_at: Time.current)
  end

  def destroy!
    update_columns(revoked_at: Time.current)
  end
end
