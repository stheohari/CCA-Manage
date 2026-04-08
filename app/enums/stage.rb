# frozen_string_literal: true

# class stage enum for stages of purchase request process
# Requestor -> MEE Safety Review -> MEE Finance Review -> Order Approved -> Order Placed

class Stage
  VALUES = [
    REQUESTED = 'requested',
    MEE_SAFETY_REVIEW = 'mee_safety_review',
    MEE_FINANCE_REVIEW = 'mee_finance_review',
    ORDER_APPROVED = 'order_approved',
    ORDER_PLACED = 'order_placed'
  ].freeze

  COMPLETED_STAGES = [
    Stage::ORDER_PLACED,
    Stage::ORDER_APPROVED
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

  def self.humanise(value)
    nil unless valid?(value)

    case value
    when 'requested'
      'Requested'
    when 'mee_safety_review'
      'MEE Safety Review'
    when 'mee_finance_review'
      'MEE Finance Review'
    when 'order_approved'
      'Order Approved'
    when 'order_placed'
      'Order Placed'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
