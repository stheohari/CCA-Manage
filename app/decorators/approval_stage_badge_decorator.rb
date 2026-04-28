# frozen_string_literal: true

class ApprovalStageBadgeDecorator < Draper::Decorator
  delegate_all

  BADGE_BY_ACTION = {
    nil => ['badge badge-warning', 'Pending'],
    ReviewerAction::APPROVE => ['badge badge-success', 'Approved'],
    ReviewerAction::DECLINE => ['badge badge-danger', 'Rejected'],
    ReviewerAction::REQUEST_MORE_INFO => ['badge badge-info', 'More Info Requested'],
    ReviewerAction::SEND_TO_PREVIOUS_STAGE => ['badge badge-info', 'Sent Back to Previous Stage'],
    ReviewerAction::WITHDRAW => ['badge badge-warning', 'You Withdrew this Purchase Request']
  }.freeze

  def badge
    css_class, text = BADGE_BY_ACTION.fetch(
      object.reviewer_action,
      ['badge badge-secondary', 'Unknown Status']
    )

    h.content_tag(:span, text, class: css_class)
  end
end
