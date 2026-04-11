# frozen_string_literal: true

# == Schema Information
#
# Table name: item_categories
#
#  category     :string           not null, primary key
#  discarded_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  item_id      :bigint           not null, primary key
#
# Indexes
#
#  index_item_categories_on_category  (category)
#  index_item_categories_on_item_id   (item_id)
#
# Foreign Keys
#
#  fk_rails_...  (item_id => items.id)
#

# Join table linking items to their categories.
# Composite primary key (item_id, category).
# Categories are defined in the Category enum (electrical, mechanical, chemical, etc.).
# Uses soft-delete (discarded_at). Changes tracked via ItemCategoryLogChanges.

class ItemCategory < ApplicationRecord
  include ItemCategoryLogChanges

  belongs_to :item

  validates :category, presence: true, inclusion: { in: Category.all }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  # Searchable attributes of the items table
  def self.ransackable_attributes(_auth_object = nil)
    %w[category]
  end
end
