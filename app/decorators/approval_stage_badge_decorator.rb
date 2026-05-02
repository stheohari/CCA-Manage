# frozen_string_literal: true

class ApprovalStageBadgeDecorator < Draper::Decorator
  delegate_all

  BADGE_BY_ACTION = {
    nil => ['badge bg-warning text-dark', 'Pending'],
    ReviewerAction::APPROVE => ['badge bg-success', 'Approved'],
    ReviewerAction::DECLINE => ['badge bg-danger', 'Rejected'],
    ReviewerAction::REQUEST_MORE_INFO => ['badge bg-info text-dark', 'More Info Requested'],
    ReviewerAction::SEND_TO_PREVIOUS_STAGE => ['badge bg-info text-dark', 'Sent Back to Previous Stage'],
    ReviewerAction::WITHDRAW => ['badge bg-warning text-dark', 'You Withdrew this Purchase Request']
  }.freeze

  def badge
    css_class, text = BADGE_BY_ACTION.fetch(
      object.reviewer_action,
      ['badge badge-secondary', 'Unknown Status']
    )

    h.content_tag(:span, text, class: css_class)
  end
end
