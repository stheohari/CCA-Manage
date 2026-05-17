# frozen_string_literal: true

# == Schema Information
#
# Table name: notifications
#
#  id              :bigint           not null, primary key
#  cleared         :boolean          default(FALSE)
#  message         :string           not null
#  notifiable_type :string
#  priority        :string           default("not_urgent"), not null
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
# `notifiable` optionally points at what the notification is about
# (e.g. a Purchase) so the UI can deeplink to it.

class Notification < ApplicationRecord
  include Rails.application.routes.url_helpers

  has_many :user_notifications, dependent: :destroy
  has_many :receivers, through: :user_notifications, source: :receiver
  belongs_to :notifiable, polymorphic: true, optional: true

  validates :title, presence: true
  validates :message, presence: true
  validates :priority, inclusion: { in: Priority::VALUES }

  # Path to the thing this notification is about, or nil when it has no
  # linkable target (older notifications, or types we don't deeplink yet).
  def target_path
    case notifiable
    when Purchase
      purchase_path(notifiable)
    end
  end
end
