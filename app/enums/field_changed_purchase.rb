# class field changed for suppliers - to track changes in the purchase request form
# frozen_string_literal: true

class FieldChangedPurchase
  VALUES = %w[
    approval_step_id
    supplier_id budget_id
    risk_assessment_url
    technical_file_url
    brief_description
    purpose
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
      error "Invalid value for humanisation: #{value}"
    end
  end
end
