# frozen_string_literal: true

module ItemCategoryLogChanges
  extend ActiveSupport::Concern

  included do
    attr_accessor :log_creator_id

    before_create :log_create
    after_destroy :log_destroy
  end

  private

  def log_create
    categories = ItemCategory.active.where!(:item_id => item_id).map(&:category)
    ItemLog.create!(
      item_id: item_id,
      creator_id: self.log_creator_id,
      field_changed: 'categories',
      old_value: categories.join(", "),
      new_value: categories.join(", ") + ", " + category
    )
  end

  def log_destroy
    categories = ItemCategory.active.where!(:item_id => item_id).map(&:category)
    ItemLog.create!(
      item_id: item_id,
      creator_id: self.log_creator_id,
      field_changed: 'categories',
      old_value: categories.join(", ") + ", " + category,
      new_value: categories.join(", ")
    )
  end
end
