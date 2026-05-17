# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'UserNotifications#open' do
  let(:user)     { create(:user) }
  let(:purchase) { create(:purchase) }

  before { login_as(user, scope: :user) }

  def notify_user(receiver, notifiable: nil)
    notification = create(:notification, notifiable: notifiable, priority: Priority::LOW)
    create(:user_notification, notification_id: notification.id, receiver_id: receiver.id)
    notification
  end

  it 'marks the notification read and redirects to its target' do
    notification = notify_user(user, notifiable: purchase)

    get open_user_notification_path(notification.id)

    expect(response).to redirect_to(purchase_path(purchase))
    un = UserNotification.find_by(notification_id: notification.id, receiver_id: user.id)
    expect(un.discarded_at).to be_present
  end

  it 'redirects to the notifications list when there is no target' do
    notification = notify_user(user)

    get open_user_notification_path(notification.id)

    expect(response).to redirect_to(user_notifications_path)
  end

  it 'is idempotent: opening an already-read notification keeps it read' do
    notification = notify_user(user, notifiable: purchase)
    un = UserNotification.find_by(notification_id: notification.id, receiver_id: user.id)
    un.update!(discarded_at: 1.day.ago)
    original = un.discarded_at

    get open_user_notification_path(notification.id)

    expect(response).to redirect_to(purchase_path(purchase))
    expect(un.reload.discarded_at).to be_within(1.second).of(original)
  end

  it "does not let a user open someone else's notification" do
    other = create(:user)
    notification = notify_user(other, notifiable: purchase)

    expect { get open_user_notification_path(notification.id) }
      .to raise_error(ActiveRecord::RecordNotFound)
  end
end
