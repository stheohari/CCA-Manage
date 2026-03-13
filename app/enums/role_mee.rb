# class for mee role enum
# Finance Team, Safety Team, Admin Team, Finance Coord, Safety Coord, Read-only overview
# frozen_string_literal: true

class RoleMEE
  VALUES = %w[finance_team safety_team admin_team finance_coordinator safety_coordinator read_only_reviewer].freeze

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
    when 'finance_team'
      'Finance Team'
    when 'safety_team'
      'Safety Team'
    when 'admin_team'
      'Admin Team'
    when 'finance_coordinator'
      'Finance Coordinator'
    when 'safety_coordinator'
      'Safety Coordinator'
    when 'read_only_reviewer'
      'Read-only Reviewer'
    else
      error "Invalid value for humanisation: #{value}"
    end
  end
end
