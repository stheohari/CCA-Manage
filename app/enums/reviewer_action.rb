# frozen_string_literal: true

# == class for reviewer action enum
# Approve, Decline (comment required), Request More Info (comment required),
#    Send to Previous Stage (comment required, dropdown to select which stage)
#    Withdraw (done by student, comment required)

class ReviewerAction
  VALUES = [
    APPROVE = 'approve',
    DECLINE = 'decline',
    REQUEST_MORE_INFO = 'request_more_info',
    SEND_TO_PREVIOUS_STAGE = 'send_to_previous_stage',
    WITHDRAW = 'withdraw',
    UNABLE_TO_ORDER = 'unable_to_order'
  ].freeze

  def self.values
    VALUES
  end

  def self.valid?(value)
    VALUES.include?(value)
  end

  def self.from_symbol(sym)
    str = sym.to_s
    valid?(str) ? str : nil
  end

  def self.to_symbol(value)
    valid?(value) ? value.to_sym : nil
  end

  def self.humanise_past_tense(value)
    nil unless valid?(value)
    case value
    when 'approve'
      'Approved'
    when 'decline'
      'Declined'
    when 'request_more_info'
      'Requested More Info'
    when 'send_to_previous_stage'
      'Sent to Previous Stage'
    when 'withdraw'
      'Withdrawn'
    when 'unable_to_order'
      'Unable to Order'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end

  def self.humanise(value)
    nil unless valid?(value)

    case value
    when 'approve'
      'Approve'
    when 'decline'
      'Decline'
    when 'request_more_info'
      'Request More Info'
    when 'send_to_previous_stage'
      'Send to Previous Stage'
    when 'withdraw'
      'Withdraw'
    when 'unable_to_order'
      'Unable to Order'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
