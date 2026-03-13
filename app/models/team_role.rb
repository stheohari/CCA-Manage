# == Schema Information
#
# Table name: team_roles
#
#  discarded_at :datetime
#  role_name    :string           not null, primary key
#  role_type    :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
class TeamRole < ApplicationRecord
  has_many :academic_accesses, foreign_key: :role_name_id

  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
