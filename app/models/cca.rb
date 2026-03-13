# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string
#  removed_at          :datetime
#  risk_assessment_url :string
#  title               :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
# Indexes
#
#  index_ccas_on_removed_at  (removed_at)
#
class Cca < ApplicationRecord
  has_many :memberships, dependent: :restrict_with_error
  has_many :active_members, -> { where(memberships: { revoked_at: nil }) },
           through: :memberships, source: :user

  scope :active, -> { where(removed_at: nil) }
end
