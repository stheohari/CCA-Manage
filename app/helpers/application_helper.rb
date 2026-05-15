# frozen_string_literal: true

# Layout-level helpers used across most views.
# `get_nav_link_acvtive` highlights the currently-active nav link.
# `bootstrap_icon` and other shared display hlpers live here.
# Available in every controller and view via the standard Rails
# helpers convention.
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

  # helper methods to standardise the ways that date and datetime are displayed

  def get_date_numerical(date)
    date.strftime('%d/%m/%Y')
  end

  def get_datetime_numerical(date)
    date.strftime('%d/%m/%Y %H:%M')
  end

  def get_date_long(date)
    date.strftime('%b %-d, %Y')
  end

  def get_datetime_long(date)
    date.strftime('%-d %b %Y at %l:%M %p')
  end

  # value formatting

  def format_value_as_gbp(value)
    "£#{number_with_precision(value, precision: 2)}"
  end
end
