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
FactoryBot.define do
  factory :user_notification do
    receiver_id { association(:user).id }
    notification_id { association(:notification).id }
  end
end
