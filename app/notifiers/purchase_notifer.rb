class PurchaseNotifier < Noticed::event
    deliver_by :custom_db, class: "DeliveryMethods::CustomDatabase"
    
    deliver_by :email do |config|
        config.mailer = "UserMailer"
        config.method = :notification_email
    end

    required_params :title, :message
end