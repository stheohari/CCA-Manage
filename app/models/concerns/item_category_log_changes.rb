# frozen_string_literal: true

module ItemCategoryLogChanges
  extend ActiveSupport::Concern

  included do
    attr_accessor :log_creator_id
    attr_accessor :is_original_purchase
    before_create :log_create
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
    return if @is_original_purchase
    categories = ItemCategory.active.where!(item_id: item_id).map(&:category)
    new_state = categories + [category]
    update_log(old_state: categories, new_state: new_state)
  end

  def log_destroy
    remaining = ItemCategory.active.where(item_id: item_id).map(&:category)
    old_state = remaining + [category]
    update_log(old_state: old_state, new_state: remaining)
  end

  def update_log(old_state:, new_state:)

    # sort for order mismatches
    old_str = old_state.sort.join(', ')
    new_str = new_state.sort.join(', ')

    return if old_str == new_str

    recent_log = ItemLog.where(item_id: item_id,
                               creator_id: log_creator_id,
                               field_changed: 'categories')
                        .where('created_at >= ?', 3.seconds.ago).order(created_at: :desc).first
    if recent_log
      if recent_log.old_value == new_str
        # nothing actually changed, just mess
        recent_log.destroy!
      else
        # There is a change, update the recent log
        recent_log.update!(new_value: new_str)
      end
    else
      # No log made within the last 3 seconds
      # Make a new one
      ItemLog.create!(
        item_id: item_id,
        creator_id: log_creator_id,
        field_changed: 'categories',
        old_value: old_str,
        new_value: new_str
      )
    end
  end

end
