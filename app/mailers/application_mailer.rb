# frozen_string_literal: true

# Base class for every mailer in the app.
# Sets the shared from-address (no-reply@sheffield.ac.uk, branded
# CCAManage) and the shared `mailer` layout so every email looks
# consistent.
class ApplicationMailer < ActionMailer::Base
  default from: email_address_with_name('no-reply@sheffield.ac.uk', 'CCAManage')
  layout 'mailer'
end
