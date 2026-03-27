# frozen_string_literal: true

# == Schema Information
#
# Table name: notifications
#
#  id         :bigint           not null, primary key
#  cleared    :boolean          default(FALSE)
#  message    :string           not null
#  title      :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# frozen_string_literal: true

class Notification < ApplicationRecord
  has_many :user_notifications

  validates :title, presence: true
  validates :message, presence: true
end
