# frozen_string_literal: true

# class field changed for purchases - to track changes in the purchase request form

class FieldChangedPurchase
  VALUES = [
    APPROVAL_STEP_ID = 'approval_step_id',
    SUPPLER_ID = 'supplier_id',
    BUDGET_ID = 'budget_id',
    RISK_ASSESSMENT_URL = 'risk_assessment_url',
    TECHNICAL_FILE_URL = 'technical_file_url',
    BRIEF_DESCRIPTION = 'brief_description',
    PURPOSE = 'purpose'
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
    when 'approval_step_id'
      'Approval Step'
    when 'supplier_id'
      'Supplier'
    when 'budget_id'
      'Budget'
    when 'risk_assessment_url'
      'Risk Assessment URL'
    when 'technical_file_url'
      'Technical File URL'
    when 'brief_description'
      'Brief Description'
    when 'purpose'
      'Purpose'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
