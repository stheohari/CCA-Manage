# frozen_string_literal: true

# View layer helpers for rendering item info in tables and detail views.
module ItemsHelper
  # Titleises each ItemCategory's category string and joins them with a comma.
  # Example: `[ic("electrical"), ic("mechanical")]` -> "Electrical,
  # Mechanical".
  #
  # @param categories [Enumerable<ItemCategory>] the categories to format
  # @return [String] comma-separated titleised list,
  #   e.g. "Electrical, Mechanical"
  def format_categories(categories)
    categories.map{ |c| c.category.titleize }.join(', ')
  end
end