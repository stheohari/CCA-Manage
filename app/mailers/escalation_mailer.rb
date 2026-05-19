# frozen_string_literal: true

# Sends the REQ-23 escalation email to the CCA's Academic Leads plus the
# people involved in the purchase request (requestor + previous requestor
# if a takeover happened, excluding the escalator themselves).
#
# Uses bcc: to protect addresses; to: is set to the no-reply address per
# the guidance.
class EscalationMailer < ApplicationMailer
  # Sends the escalation email when a reviewer cannot make a decision
  # on a purchase and needs the CCA's Academic Lead to step in.
  #
  # Triggered from PurchasesController#escalate via delayed_job.
  # Recipients = Academic Leads + the requestor (and previous requestor
  # if a takeover happened), excluding the escalator themselves.
  #
  # @param purchase [Purchase] the request being escalated
  # @param recipients [Array<User>] users to BCC
  # @return [Mail::Message] the queued mail
  def notify_academic_leads(purchase, recipients)
    @purchase  = purchase
    @escalator = purchase.escalated_by
    @comment   = purchase.escalation_reason
    @url       = purchase_url(purchase)

    mail(
      to:      'no-reply@sheffield.ac.uk',
      bcc:     recipients.map(&:email),
      subject: "CCAManage: Purchase request escalated for #{purchase.cca.title}"
    )
  end
end
