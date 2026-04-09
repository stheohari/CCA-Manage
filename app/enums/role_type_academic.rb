# frozen_string_literal: true

# class academic role type enum for academic access role names
# this is used to validate the role name of an academic access and
#    to provide a list of valid role names for selection in the UI.
# Custom, Project_Lead, Finance_Officer, Academic_Lead, Safety_Officer, Student

class RoleTypeAcademic
  VALUES = [
    CUSTOM = 'custom',
    PROJECT_LEAD = 'project_lead',
    FINANCE_OFFICER = 'finance_officer',
    ACADEMIC_LEAD = 'academic_lead',
    SAFETY_OFFICER = 'safety_officer',
    STUDENT = 'student'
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
    when 'custom'
      'Custom'
    when 'project_lead'
      'Project Lead'
    when 'finance_officer'
      'Finance Officer'
    when 'academic_lead'
      'Academic Lead'
    when 'safety_officer'
      'Safety Officer'
    when 'student'
      'Student'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
