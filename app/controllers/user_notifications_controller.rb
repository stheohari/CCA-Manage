class UserNotificationsController < ApplicationController
    before_action :authenticate_user!

    def index
        @user_notifications = current_user.user_notifications.includes(:notification).order(created_at: :desc)
    end

    def update
        @user_notification = current_user.user_notifications.find_by!(notification_id: params[:id])
        
        if @user_notification.update(discarded_at: Time.current)
        redirect_back fallback_location: user_notifications_path, notice: "Notification cleared"
        end
    end

    def clear_all
        current_user.user_notifications.active.update_all(discarded_at: Time.current)
        redirect_back fallback_location: user_notifications_path, notice: "All cleared"
    end
end