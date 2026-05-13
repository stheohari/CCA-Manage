# frozen_string_literal: true

class NotificationService
  def self.send_to(users:, title:, message:, priority:)
    users = Array(users)

    Notification.transaction do
      notification = Notification.create!(
        title: title,
        message: message,
        priority: priority
      )

      users.each do |user|
        UserNotification.create!(
          notification: notification,
          receiver: user
        )
      end
    end
  end
end
