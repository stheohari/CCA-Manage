# frozen_string_literal: true

# Tiny display helper for item categories on purchase show/items
# index pages.
module ItemsHelper
  # Titleizes each category name and joins them with a comma.
  # Used in compact rows where the badges would take too much space.
  #
  # @param categories [Enumerable<ItemCategory>] the categories to render
  # @return [String] e.g. "Mechanical, Electrical"
  def format_categories(categories)
    categories.map{ |c| c.category.titleize }.join(', ')
  end
end