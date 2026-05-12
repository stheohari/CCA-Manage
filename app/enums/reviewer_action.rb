# frozen_string_literal: true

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
    case value
    when 'approve' then 'Approved'
    when 'decline' then 'Declined'
    when 'request_more_info' then 'Requested More Info'
    when 'send_to_previous_stage' then 'Sent to Previous Stage'
    when 'withdraw' then 'Withdrawn'
    when 'unable_to_order' then 'Unable to Order'
    else raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end

  def self.humanise(value)
    case value
    when 'approve' then 'Approve'
    when 'decline' then 'Decline'
    when 'request_more_info' then 'Request More Info'
    when 'send_to_previous_stage' then 'Send to Previous Stage'
    when 'withdraw' then 'Withdraw'
    when 'unable_to_order' then 'Unable to Order'
    else raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
