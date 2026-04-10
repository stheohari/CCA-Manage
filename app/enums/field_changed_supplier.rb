# frozen_string_literal: true

# class for field changed for suppliers - to track changes in the supplier logs

class FieldChangedSupplier
  VALUES = [
    SUPPLIER_NAME = 'supplier_name',
    SUPPLIER_CODE = 'supplier_code',
    TRUSTED = 'trusted',
    DELETED_AT = 'deleted_at'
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
    when 'supplier_name'
      'Supplier Name'
    when 'supplier_code'
      'Supplier Code'
    when 'trusted'
      'Trusted'
    when 'deleted_at'
      'Deleted At'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
