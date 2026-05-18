# frozen_string_literal: true

# Sends the REQ-22 takeover notice to the displaced student. Single
# recipient, so to: is set directly.
class TakeoverMailer < ApplicationMailer
  # Sends an email to the original requestor when an elevated CCA
  # member takes over their purchase request.
  #
  # Triggered from PurchasesController#takeover via delayed_job.
  # Single recipient (the displaced student), so this uses: `to:`
  # rather than BCC.
  #
  # @param purchase [Purchase] the request that was taken over
  # @param takeover_user [User] the elevated student who took over
  # @param displaced_user [User] the original requestor being notified
  # @param reason [String] the comment the takeover_user provided
  # @return [Mail::Message] the queued mail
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
