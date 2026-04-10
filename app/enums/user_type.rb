# frozen_string_literal: true

# class user type enum for mee staff, student or nothing - defines access for many

class UserType
  # student and academic staff are both covered under ACADEMIC, only mee / admin stored as STAFF,
  #     NONE is for users not relevant to the system who can still log in due to MUSE SSO
  VALUES = [
    STAFF = 'staff',
    ACADEMIC = 'academic',
    NONE = 'none'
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
    when 'staff'
      'Staff'
    when 'academic'
      'Academic'
    when 'none'
      'None'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
