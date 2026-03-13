# frozen_string_literal: true

# == Schema Information
#
# Table name: memberships
#
#  id             :bigint           not null, primary key
#  revoked_at     :datetime
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint
#  cca_id         :bigint           not null
#  role_name_id   :string
#  user_id        :bigint           not null
#
# Indexes
#
#  index_memberships_on_active_user    (user_id) UNIQUE WHERE (revoked_at IS NULL)
#  index_memberships_on_assigned_by_id (assigned_by_id)
#  index_memberships_on_cca_id         (cca_id)
#  index_memberships_on_revoked_at     (revoked_at)
#  index_memberships_on_user_id        (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (role_name_id => team_roles.role_name)
#  fk_rails_...  (user_id => users.id)
#
class Membership < ApplicationRecord
  include TrackableHistory

  MAIN_ROLES = %w[finance_officer safety_officer project_lead].freeze

  belongs_to :user
  belongs_to :cca
  belongs_to :team_role, foreign_key: :role_name_id, primary_key: :role_name, optional: true
  belongs_to :assigned_by, class_name: 'User', optional: true

  validates :role_name_id, inclusion: { in: MAIN_ROLES }, allow_nil: true
  validate  :one_active_membership_per_user, if: -> { revoked_at.nil? }

  scope :active,  -> { where(revoked_at: nil) }
  scope :revoked, -> { where.not(revoked_at: nil) }
  scope :for_cca, ->(cca_id) { where(cca_id: cca_id) }

  def active?
    revoked_at.nil?
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  private

  def one_active_membership_per_user
    scope = self.class.active.where(user_id: user_id)
    scope = scope.where.not(id: id) if persisted?
    errors.add(:user_id, 'already has an active CCA membership') if scope.exists?
  end
end
