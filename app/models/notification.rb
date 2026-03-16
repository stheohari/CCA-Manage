# == Schema Information
#
# Table name: notifications
#
#  id         :bigint           not null, primary key
#  cleared    :boolean          default(FALSE)
#  message    :string
#  title      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Notification < ApplicationRecord
  has_many :user_notifications
end
