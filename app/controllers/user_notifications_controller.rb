# frozen_string_literal: true

class UserNotificationsController < ApplicationController
  include Pagy::Method

  before_action :authenticate_user!

  def index
    scoped = current_user.user_notifications
                         .includes(:notification)
                         .references(:notification)
                         .order(Arel.sql(
                                  "CASE
                        WHEN discarded_at IS NULL AND notifications.priority = 'urgent' THEN 1
                        WHEN discarded_at IS NULL AND notifications.priority = 'non_urgent' THEN 2
                        ELSE 3
                        END ASC,
                        user_notifications.created_at DESC"
                                ))
    @pagy, @user_notifications = pagy(scoped, items: 10)
  end

  def update
    @user_notification = current_user.user_notifications.find_by!(notification_id: params[:id])

    if @user_notification.discarded_at.present?
      @user_notification.update(discarded_at: nil)
      notice_msg = 'Notification marked as unread.'
    else
      @user_notification.update(discarded_at: Time.current)
      notice_msg = 'Notification marked as read.'
    end
    redirect_to user_notifications_path, notice: notice_msg
  end

  def clear_all
    current_user.user_notifications.active.update_all!(discarded_at: Time.current)
    redirect_back_or_to(user_notifications_path, notice: 'All cleared')
  end
end
