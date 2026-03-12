# class for reviewer action enum
# Approve, Decline (comment required), Request More Info (comment required),
#    Send to Previous Stage (comment required, dropdown to select which stage)
# frozen_string_literal: true

class ReviewerAction
  VALUES = %w[approve decline request_more_info send_to_previous_stage].freeze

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
    else
      error "Invalid value for humanisation: #{value}"
    end
  end
end
