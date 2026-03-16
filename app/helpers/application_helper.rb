require 'pathname'

module ApplicationHelper
  # commented temporarily whilst routes are still being set up
  # def is_nav_button_active(path)
  #   if current_page?(path)
  #     'nav-link d-flex align-items-center gap-2 active'
  #   else
  #     'nav-link d-flex align-items-center gap-2'
  # end

  def is_readable_file_path?(file_path)
    file = Pathname.new(file_path)
    file.exist? && !file.directory? && file.readable?
  end
end
