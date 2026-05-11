# frozen_string_literal: true

class Priority
  HIGH = 'high'
  MEDIUM = 'medium'
  LOW = 'low'
  URGENT = HIGH
  NOT_URGENT = MEDIUM

  VALUES = [HIGH, MEDIUM, LOW].freeze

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
    case value
    when HIGH then 'High'
    when MEDIUM then 'Medium'
    when LOW then 'Low'
    else raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
