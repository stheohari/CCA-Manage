# frozen_string_literal: true

module ApplicationHelper
  # highlights nav button linking to current page
  def get_nav_link_active(path)
    if current_page?(path)
      'nav-link active'
    else
      'nav-link'
    end
  end

  # highlights active cca for cca switch dropdown
  def get_active_cca(cca_id)
    if @user_cca&.id == cca_id
      'dropdown-item active'
    else
      'dropdown-item'
    end
  end

  def format_value_as_gbp(value)
    "£#{number_with_precision(value, precision: 2)}"
  end
end
