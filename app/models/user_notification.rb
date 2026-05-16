# frozen_string_literal: true
# Join table linking notifications to recipient users.
# Uses composite primary key (receiver_id, notification_id).
# Supports soft-delete (discarded_at) for dismissing without deleting.
# == Schema Information
#
# Table name: user_notifications
#
#  discarded_at    :datetime
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  notification_id :bigint           not null, primary key
#  receiver_id     :bigint           not null, primary key
#
# Indexes
#
#  index_user_notifications_on_notification_id  (notification_id)
#  index_user_notifications_on_receiver_id      (receiver_id)
#
# Foreign Keys
#
#  fk_rails_...  (notification_id => notifications.id)
#  fk_rails_...  (receiver_id => users.id)
#
class UserNotification < ApplicationRecord
  scope :active, -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed

  belongs_to :receiver, class_name: 'User'
  belongs_to :notification

  def destroy
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Notification was sent to user",
      actor_name: "System",
      actor_type: "SYSTEM",
      actor_id: nil,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {notification: self.notification.title}, user: self.receiver.username},
      effects: {user: self.receiver_id},
      data: {},
      )
  end

  def log_destroyed
    receiver_type = "SYSTEM"
    if self.receiver.user_type == UserType::ACADEMIC
      receiver_type = self.receiver.active_academic_accesses&.first&.team_role.role_type
    end
    if self.escalated_by.user_type == UserType::STAFF
      receiver_type = self.receiver.active_staff_accesses&.first&.role
    end
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Notification was read by to user",
      actor_name: self.receiver.username || "System",
      actor_type: receiver_type,
      actor_id: self.receiver_id,
      action: "DELETE",
      importance: "LOW",
      associated: {primary: {notification: self.notification.title}, user: self.receiver.username},
      effects: {user: self.receiver_id},
      data: {},
      )
  end
end
