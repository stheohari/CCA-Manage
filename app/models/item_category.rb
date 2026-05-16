# frozen_string_literal: true

# == Schema Information
#
# Table name: item_categories
#
#  category     :string           not null, primary key
#  discarded_at :datetime
#  kind         :string           default("predefined"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  item_id      :bigint           not null, primary key
#
# Indexes
#
#  index_item_categories_on_category  (category)
#  index_item_categories_on_item_id   (item_id)
#  index_item_categories_on_kind      (kind)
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

  KINDS = %w[predefined custom].freeze
  CUSTOM_MAX_LENGTH = 50

  belongs_to :item

  validates :kind, presence: true, inclusion: { in: KINDS }

  # Predefined rows must be one of the Category enum values. Custom rows
  # hold whatever free text the student typed, capped at
  # CUSTOM_MAX_LENGTH (the old items.custom_category limit).
  validates :category, presence: true
  validates :category, inclusion: { in: Category.all }, if: :predefined?
  validates :category, length: { maximum: CUSTOM_MAX_LENGTH }, if: :custom?

  scope :active,     -> { where(discarded_at: nil) }
  scope :discarded,  -> { where.not(discarded_at: nil) }
  scope :predefined, -> { where(kind: 'predefined') }
  scope :custom,     -> { where(kind: 'custom') }

  # True for a row backed by the Category enum.
  def predefined?
    kind == 'predefined'
  end

  # True for a free-text category the student typed themselves.
  def custom?
    kind == 'custom'
  end

  # Label for display. Predefined rows go through the Category enum's
  # humanise; custom rows are shown exactly as the student typed them.
  # Views and decorators should use this instead of branching on kind
  # themselves.
  def display_name
    custom? ? category : Category.humanise(category)
  end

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
    %w[category kind]
  end
end
