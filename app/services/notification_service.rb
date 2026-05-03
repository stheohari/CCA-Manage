# Service for sending notifications to users

# This service creates a Notification record and associated UserNotification records for each recipient.
# The priority can be set to 'urgent' or 'not_urgent',
# which will affect how notifications are ordered in the user's notification list.

# Example usage:
# NotificationService.send_to(
#  users: [user1, user2],
#  title: 'New Purchase Request',
#  message: 'A new purchase request has been submitted and requires your approval.',
#  priority: 'urgent'
# )

# frozen_string_literal: true

class NotificationService
  def self.send_to(users:, title:, message:, priority:)
    users = Array(users)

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
