# frozen_string_literal: true

# Sends in-app notifications to one or more users.
#
# Creates a single Notification record and a UserNotification row
# for each recipient so each user sees it independently and can
# mark it read on their own.
#
# Priority controls sort order on the notifications page:
# urgent items appear above non-urgent.
#
# @example Notify two reviewers about a new submission
#   NotificationService.send_to(
#     users: [reviewer_a, reviewer_b],
#     title: 'New Purchase Request',
#     message: 'A new purchase request needs your review.',
#     priority: Priority::URGENT
#   )
class NotificationService
  # Creates a notification and fans out a UserNotification per recipient.
  #
  # @param users [User, Enumerable<User>] one user or a collection
  # @param title [String] short heading shown on the bell dropdown
  # @param message [String] body text shown on the notifications page
  # @param priority [String] one of Priority::VALUES
  # @param notifiable [ActiveRecord::Base, nil] optional record the
  #   notification is about (e.g. a Purchase), used for deep-linking
  # @return [Notification] the created notification record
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
