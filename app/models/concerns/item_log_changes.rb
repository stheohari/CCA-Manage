# frozen_string_literal: true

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
