# frozen_string_literal: true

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

# Join table linking notifications to recipient users.
# Uses composite primary key (receiver_id, notification_id).
# Supports soft-delete (discarded_at) for dismissing without deleting.

class UserNotification < ApplicationRecord
  scope :active, -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  belongs_to :receiver, class_name: 'User'
  belongs_to :notification

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
