# frozen_string_literal: true

# Adds add/remove audit entries to the Item model.
# Whenever an item is created or destroyed, writes an ItemLog row with
# field_changed set to 'item_added' or 'item_removed'.
#
# Pairs with the LogChanges concern, which handles field-level updates.
# Items created as part of the original purchase submission skip the
# 'item_added' log to avoid noise: set `is_original_purchase = true`
# on the item before saving.
#
# @note Set `log_creator_id` on the item before saving so the audit
#   entry records who triggered it.
module ItemLogChanges
  extend ActiveSupport::Concern

  included do
    attr_accessor :log_creator_id
    attr_accessor :is_original_purchase
    after_create :log_create
    after_destroy :log_destroy

    after_initialize :set_is_original_purchase_default
  end

  def set_is_original_purchase_default
    if @is_original_purchase.nil?
      @is_original_purchase = false
    end
  end

  private

  def log_create
    return if is_original_purchase
    ItemLog.create!(
      item_id: id,
      creator_id: log_creator_id,
      field_changed: 'item_added',
      old_value: '',
      new_value: ''
    )
  end

  def log_destroy
    ItemLog.create!(
      item_id: id,
      creator_id: log_creator_id,
      field_changed: 'item_removed',
      old_value: '',
      new_value: ''
    )
  end
end
