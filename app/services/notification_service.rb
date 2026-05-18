# frozen_string_literal: true

class NotificationService
  def self.send_to(users:, title:, message:, priority:, notifiable: nil)
    users = Array(users)

    Notification.transaction do
      notification = Notification.create!(
        title: title,
        message: message,
        priority: priority,
        notifiable: notifiable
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
