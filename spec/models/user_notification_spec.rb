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
require 'rails_helper'

RSpec.describe UserNotification do
  it 'belongs to a receiver' do
    expect(described_class.reflect_on_association(:receiver).macro).to eq(:belongs_to)
  end

  it 'belongs to a notification' do
    expect(described_class.reflect_on_association(:notification).macro).to eq(:belongs_to)
  end

  it 'soft deletes with discarded_at' do
    user = create(:user)
    notification = Notification.create!(title: 'Test', message: 'Test')
    un = described_class.create!(receiver_id: user.id, notification_id: notification.id)
    un.destroy
    expect(un.reload.discarded_at).to be_present
  end
end
