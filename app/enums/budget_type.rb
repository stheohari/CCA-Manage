# frozen_string_literal: true

# class for enum budget type, which can be either cost_centre or x_account.
# this is used in the Budget model to specify the type of budget.
class BudgetType
  VALUES = [
    COST_CENTRE = 'cost_centre',
    X_ACCOUNT = 'x_account'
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
    when 'cost_centre'
      'Cost Centre'
    when 'x_account'
      'X Account'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end

  def self.from_humanised(value)
    nil unless ['Cost Centre', 'X Account'].include?(value)

    case value
    when 'Cost Centre'
      'cost_centre'
    when 'X Account'
      'x_account'
    else
      raise(ArgumentError, "Invalid value to take from humanised: #{value}")
    end
  end
end
