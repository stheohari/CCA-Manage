# frozen_string_literal: true

# class for mee role enum
# Finance Team, Safety Team, Admin Team, CCA Technician, Finance Coord, Safety Coord, Read-only overview

class RoleMee
  VALUES = [
    ADMIN_TEAM = 'admin_team',
    CCA_TECHNICIAN = 'cca_technician',
    FINANCE_TEAM = 'finance_team',
    FINANCE_COORDINATOR = 'finance_coordinator',
    SAFETY_TEAM = 'safety_team',
    SAFETY_COORDINATOR = 'safety_coordinator',
    READ_ONLY_REVIEWER = 'read_only_reviewer'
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
    when 'finance_team'
      'Finance Team'
    when 'safety_team'
      'Safety Team'
    when 'admin_team'
      'Admin Team'
    when 'cca_technician'
      'CCA Technician'
    when 'finance_coordinator'
      'Finance Coordinator'
    when 'safety_coordinator'
      'Safety Coordinator'
    when 'read_only_reviewer'
      'Read-only Reviewer'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
