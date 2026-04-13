# frozen_string_literal: true

module ItemsHelper
  # titleize each category, and join them with a comma
  def format_categories(categories)
    categories.map{ |c| c.category.titleize }.join(', ')
  end
end