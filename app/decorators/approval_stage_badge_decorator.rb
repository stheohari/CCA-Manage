# frozen_string_literal: true

# Renders the coloured status badge shown next to an approval step
# in the purchase timeline.
#
# Each ReviewerAction maps to a Bootstrap badge colour and label,
# defined in BADGE_BY_ACTION. A nil action means "pending review"
# and renders as the yellow Pending badge. Unknown actions fall
# back to a grey Unknown Status badge so the UI never blanks out.
class ApprovalStageBadgeDecorator < Draper::Decorator
  delegate_all

  # Maps each ReviewerAction to its [css_class, label] pair. A nil key
  # is the "pending review" case. Anything not in here falls back to a
  # grey Unknown Status badge in #badge.
  BADGE_BY_ACTION = {
    nil => ['badge bg-warning text-dark', 'Pending'],
    ReviewerAction::APPROVE => ['badge bg-success', 'Approved'],
    ReviewerAction::DECLINE => ['badge bg-danger', 'Rejected'],
    ReviewerAction::REQUEST_MORE_INFO => ['badge bg-info text-dark', 'More Info Requested'],
    ReviewerAction::SEND_TO_PREVIOUS_STAGE => ['badge bg-info text-dark', 'Sent Back to Previous Stage'],
    ReviewerAction::WITHDRAW => ['badge bg-warning text-dark', 'You Withdrew this Purchase Request']
  }.freeze

  # Builds the badge HTML for the wrapped ApprovalStep.
  #
  # @return [ActiveSupport::SafeBuffer] a `<span>` with the right
  #   colour class and label for the step's current reviewer_action
  def badge
    css_class, text = BADGE_BY_ACTION.fetch(
      object.reviewer_action,
      ['badge bg-secondary', 'Unknown Status']
    )

    h.content_tag(:span, text, class: css_class)
  end
end
