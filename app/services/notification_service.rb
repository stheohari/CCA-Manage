class NotificationService
  def self.send_to(users:, title:, message:, priority: "not_urgent")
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