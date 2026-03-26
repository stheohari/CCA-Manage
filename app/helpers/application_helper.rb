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

  # temp method
  def get_nav_link_active_sublink(path)
    if request.fullpath.start_with?(path)
      'nav-link active'
    else
      'nav-link'
    end
  end
end
