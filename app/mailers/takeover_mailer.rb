# frozen_string_literal: true

# Sends the REQ-22 takeover notice to the displaced student. Single
# recipient, so to: is set directly.
class TakeoverMailer < ApplicationMailer
  def takeover_notice(purchase, takeover_user, displaced_user, reason)
    @purchase       = purchase
    @takeover_user  = takeover_user
    @displaced_user = displaced_user
    @reason         = reason
    @url            = purchase_url(purchase)

    mail(
      to:      displaced_user.email,
      subject: 'CCAManage: Your purchase request has been taken over'
    )
  end
end
