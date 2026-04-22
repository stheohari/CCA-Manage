class DeliveryMethods::CustomDatabase < Noticed:DeliveryMethods
    def deliver
        ActiveRecord::Base.transaction do
            content = Notification.find_or_create_by!(
                title: event.params[:title],
                message: event.params[:message]
                priority: event.params[:priority]
            )
            UserNotification.find_or_create_by!(
                notification: content,
                receiver: recipient.id
            )
        end
    end
end