# frozen_string_literal: true

# class for enum priority, which can be urgent or not urgent
# this is used in the Notification model to specify the urgency of notification.
class Priority
  VALUES = [
    URGENT = 'urgent',
    NOT_URGENT = 'not_urgent'
  ].freeze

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
    when 'urgent'
      'Urgent'
    when 'not_urgent'
      'Not Urgent'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
