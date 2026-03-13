# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string
#  discarded_at        :datetime
#  risk_assessment_url :string
#  title               :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class Cca < ApplicationRecord
  has_many :memberships, dependent: :restrict_with_error
  has_many :active_members, -> { where(memberships: { revoked_at: nil }) },
           through: :memberships, source: :user
  has_many :purchases
  has_many :academic_accesses
  has_many :budgets
  has_many :budget_data, through: :budgets

  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
