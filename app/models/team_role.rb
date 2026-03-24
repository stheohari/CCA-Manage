# == Schema Information
#
# Table name: team_roles
#
#  id           :bigint           not null
#  discarded_at :datetime
#  role_name    :string           not null, primary key
#  role_type    :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
class TeamRole < ApplicationRecord
  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
