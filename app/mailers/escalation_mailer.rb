# frozen_string_literal: true

# Sends the REQ-23 escalation email to the CCA's Academic Leads plus the
# people involved in the purchase request (requestor + previous requestor
# if a takeover happened, excluding the escalator themselves).
#
# Uses bcc: to protect addresses; to: is set to the no-reply address per
# the guidance.
class EscalationMailer < ApplicationMailer
  def notify_academic_leads(purchase, recipients)
    @purchase  = purchase
    @escalator = purchase.escalated_by
    @comment   = purchase.escalation_reason
    @url       = purchase_url(purchase)

    mail(
      to:       'no-reply@sheffield.ac.uk',
      bcc:      recipients.map(&:email),
      reply_to: @escalator&.email,
      subject:  "CCAManage: Purchase request escalated for #{purchase.cca.title}"
    )
  end
end
