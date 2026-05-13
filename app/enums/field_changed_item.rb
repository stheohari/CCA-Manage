# class field changed for purchases - to track changes in the purchase request form
# frozen_string_literal: true

class FieldChangedItem
  VALUES = [
    DESCRIPTION = 'description',
    PRODUCT_CODE = 'product_code',
    PRODUCT_URL = 'product_url',
    QUANTITY = 'quantity',
    UNIT_COST = 'unit_cost',
    VAT_INCLUDED = 'vat_included',
    CATEGORIES = 'categories',
    CUSTOM_CATEGORY = 'custom_category',
    ITEM_REMOVED = 'item_removed',
    ITEM_ADDED = 'item_added',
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
    when 'description'
      'Description'
    when 'product_code'
      'Product Code'
    when 'product_url'
      'Product URL'
    when 'quantity'
      'Quantity'
    when 'unit_cost'
      'Unit Cost'
    when 'vat_included'
      'Vat Included'
    when 'categories'
      'Categories'
    when 'custom_category'
      'Custom Category'
    when 'item_removed'
      'Removed'
    when 'item_added'
      'Added'
    else
      raise(ArgumentError, "Invalid value for humanisation: #{value}")
    end
  end
end
