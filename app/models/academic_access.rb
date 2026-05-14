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

# Links a user to a CCA with a specific team role.
# This is the primary membership table
# Uses soft-revocation (revoked_at) rather than deletion.
# Records who assigned the access (assigned_by_id) for auditing.

class AcademicAccess < ApplicationRecord
  include TrackableHistory

  belongs_to :user
  belongs_to :cca
  belongs_to :team_role
  belongs_to :assigned_by, class_name: 'User', optional: true

  scope :active,    -> { where(revoked_at: nil) }
  scope :discarded, -> { where.not(revoked_at: nil) }

  def destroy
    update_columns(revoked_at: Time.current)
  end

  def destroy!
    update_columns(revoked_at: Time.current)
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[assigned_by_id cca_id created_at id revoked_at team_role_id updated_at user_id]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[assigned_by team_role cca]
  end
end
