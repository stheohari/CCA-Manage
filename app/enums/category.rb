# frozen_string_literal: true

# class Category enum for categorising items in purchase requests
class Category
  VALUES = [
    ELECTRICAL = 'electrical',
    MECHANICAL = 'mechanical',
    CHEMICAL = 'chemical',
    WIRING = 'wiring',
    MATERIAL = 'material',
    SYSTEM = 'system',
    CIRCUITS = 'circuits',
    SOFTWARE = 'software',
    OTHER = 'other'
  ].freeze

  def self.all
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
    when 'electrical'
      'Electrical'
    when 'mechanical'
      'Mechanical'
    when 'chemical'
      'Chemical'
    when 'wiring'
      'Wiring'
    when 'material'
      'Material'
    when 'system'
      'System'
    when 'circuits'
      'Circuits'
    when 'software'
      'Software'
    when 'other'
      'Other'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
