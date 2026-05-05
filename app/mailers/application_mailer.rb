# frozen_string_literal: true

class ApplicationMailer < ActionMailer::Base
  default from: email_address_with_name('no-reply@sheffield.ac.uk', 'CCAManage')
  layout 'mailer'
end
