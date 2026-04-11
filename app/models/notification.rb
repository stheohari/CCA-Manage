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

# A system notification. Notifications are never deleted (audit trail).
# Linked to recipient users via UserNotification join table.
# The cleared flag allows marking as read without deleating it.

class Notification < ApplicationRecord
  has_many :user_notifications

  validates :title, presence: true
  validates :message, presence: true
end
