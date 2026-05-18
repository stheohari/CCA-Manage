# frozen_string_literal: true

# Manages the per-user notification feed.
#
# `#index` renders the notifications page with unread items first,
# sorted by urgency then created_at.
# `#update` toggles a notification's read/unread state via the
# `#discarded_at` column on UserNotification (read = discarded).
# `#clear_all` discards every active notification for the user.
class UserNotificationsController < ApplicationController
  # GET /notifications. Renders the notifications page with unread
  # items first, then read items underneath. Each group is sorted by
  # priority (high, medium, low) and then by created_at descending.
  def index
    @q = current_user.user_notifications
                     .includes(:notification)
                     .references(:notification)
                     .order(Arel.sql("
                                    CASE
                                      WHEN user_notifications.discarded_at IS NULL AND notifications.priority = 'high' THEN 1
                                      WHEN user_notifications.discarded_at IS NULL AND notifications.priority = 'medium' THEN 2
                                      WHEN user_notifications.discarded_at IS NULL AND notifications.priority = 'low' THEN 3
                                      ELSE 4
                                    END ASC,
                                    user_notifications.created_at DESC
                                  ")).ransack(global_search_params)

    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10

    @pagy, @user_notifications = pagy(@q.result, limit: result_limit)
  end

  # PATCH /notifications/:id. Toggles a notification's read state by
  # flipping its discarded_at column (read = discarded). Redirects
  # back with a confirming flash.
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

  # Open a notification: mark it read (if unread), then go to whatever it
  # is about (e.g. the purchase). Falls back to the list when the
  # notification has no linkable target.
  def open
    user_notification = current_user.user_notifications.find_by!(notification_id: params[:id])
    user_notification.update(discarded_at: Time.current) if user_notification.discarded_at.nil?

    target = user_notification.notification.target_path
    redirect_to(target.presence || user_notifications_path)
  end

  # POST /notifications/clear_all. Marks every active notification as
  # read by setting discarded_at on each one.
  def clear_all
    current_user.user_notifications.active.update_all(discarded_at: Time.current)
    redirect_back_or_to(user_notifications_path, notice: 'All cleared')
  end
end
