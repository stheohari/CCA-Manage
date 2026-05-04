# frozen_string_literal: true

# class for enum training module type.
# used in the training_modules model to specify the base training type.
class TrainingType
  VALUES = [
    FINANCE = 'finance',
    SAFETY = 'safety',
    CUSTOM = 'custom'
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
    when 'finance'
      'Finance'
    when 'safety'
      'Safety'
    when 'custom'
      'Custom'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
