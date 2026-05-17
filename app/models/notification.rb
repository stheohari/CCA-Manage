# frozen_string_literal: true

# == Schema Information
#
# Table name: notifications
#
#  id              :bigint           not null, primary key
#  cleared         :boolean          default(FALSE)
#  message         :string           not null
#  notifiable_type :string
#  priority        :string           default("medium"), not null
#  title           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  notifiable_id   :bigint
#
# Indexes
#
#  index_notifications_on_notifiable  (notifiable_type,notifiable_id)
#

# A system notification. Notifications are never deleted (audit trail).
# Linked to recipient users via UserNotification join table.
# The cleared flag allows marking as read without deleting it.

class Notification < ApplicationRecord
  has_many :user_notifications, dependent: :destroy
  has_many :receivers, through: :user_notifications, source: :receiver

  validates :title, presence: true
  validates :message, presence: true
  validates :priority, inclusion: { in: Priority::VALUES }
end
