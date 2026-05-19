# frozen_string_literal: true

# Generic view helpers reused across the entire app. Navigation
# highlighting, the active CCA marker in the CCA switcher, date/
# datetime formatting conventions, and currency formatting. Anything
# view layer that doesn't belong to a specific resource ends up here.
module ApplicationHelper
  # Returns the CSS class for a nav link. Adds the `active` modifier
  # when the given path matches the current page.
  #
  # @param path [String] the path the nav link points to
  # @return [String] either `"nav-link active"` or `"nav-link"`
  def get_nav_link_active(path)
    if current_page?(path)
      'nav-link active'
    else
      'nav-link'
    end
  end

  # Returns the CSS class for a CCA switch-dropdown item. Adds the
  # `active` modifier when the given CCA id matches the currently
  # selected CCA (`@user_cca`).
  #
  # @param cca_id [Integer] the CCA id of the dropdown item being rendered
  # @return [String] either `"dropdown-item active"` or `"dropdown-item"`
  def get_active_cca(cca_id)
    if @user_cca&.id == cca_id
      'dropdown-item active'
    else
      'dropdown-item'
    end
  end

  # `dd/mm/yyyy` short numerical date (e.g. "14/05/2026"). Used in
  # audit tables and anywhere the year is needed but space is tight.
  #
  # @param date [Date, Time, DateTime] the date to format
  # @return [String] formatted date string
  def get_date_numerical(date)
    date.strftime('%d/%m/%Y')
  end

  # `dd/mm/yyyy HH:MM` short numerical date+time (e.g. "14/05/2026
  # 13:45"). Used on audit/timeline rows.
  #
  # @param date [Time, DateTime] the datetime to format
  # @return [String] formatted datetime string
  def get_datetime_numerical(date)
    date.strftime('%d/%m/%Y %H:%M')
  end

  # `Mon D, YYYY` long-form date (e.g. "May 14, 2026"). Used in
  # body-copy contexts where a human readable date is preferred over
  # the numerical form.
  #
  # @param date [Date, Time, DateTime] the date to format
  # @return [String] formatted date string
  def get_date_long(date)
    date.strftime('%b %-d, %Y')
  end

  # `D Mon YYYY at h:MM am/pm` long-form date+time (e.g. "14 May 2026
  # at 1:45 pm"). Used in notification bodies and email templates
  # where a friendlier datetime is appropriate.
  #
  # @param date [Time, DateTime] the datetime to format
  # @return [String] formatted datetime string
  def get_datetime_long(date)
    date.strftime('%-d %b %Y at %l:%M %p')
  end

  # Formats a numeric value as a pounds-sterling figure (e.g.
  # "£123.45"). Always shows two decimal places.
  #
  # @param value [Numeric] the value in £
  # @return [String] formatted GBP string with the `£` symbol
  def format_value_as_gbp(value)
    "£#{number_with_precision(value, precision: 2)}"
  end

  # Accessible name for the notifications control. Includes the unread
  # count so screen-reader users hear "Notifications, 3 unread" instead
  # of just "Notifications" with an unannounced number badge (WCAG 4.1.2).
  def notifications_aria_label(unread_count)
    return 'Notifications' unless unread_count.positive?

    count = unread_count > 99 ? 'over 99' : unread_count
    "Notifications, #{count} unread"
  end

  # Renders a Bootstrap icon that is purely decorative: hidden from
  # assistive tech and out of the tab order (WCAG 1.1.1). This is the
  # correct choice for almost every icon in the app, i.e. any icon that
  # sits beside visible text or inside an already labelled control.
  def decorative_icon(name, **opts)
    aria = { hidden: true }.merge(opts.delete(:aria) || {})
    bootstrap_icon(name, opts.merge(focusable: 'false', aria: aria))
  end

  # Renders a Bootstrap icon that itself carries meaning and is the only
  # thing in its context (no adjacent text). Gives it an accessible name.
  # Prefer labelling the parent control where possible; reserve this for
  # standalone status icons.
  def labelled_icon(name, label:, **opts)
    bootstrap_icon(name, opts.merge(role: 'img', aria: { label: label }))
  end

  # Visually-hidden data table giving a chart SVG/canvas a text
  # alternative for screen-reader users (WCAG 1.1.1). Charts can't be
  # made accessible directly, so we render the same numbers as a real
  # table alongside them.
  def chart_data_table(caption:, headers:, rows:)
    content_tag(:table, class: 'visually-hidden') do
      concat content_tag(:caption, caption)
      concat content_tag(:thead,
        content_tag(:tr, safe_join(headers.map { |h| content_tag(:th, h, scope: 'col') })))
      concat content_tag(:tbody, safe_join(rows.map { |cells|
        content_tag(:tr, safe_join(cells.map { |c| content_tag(:td, c) }))
      }))
    end
  end

  def dashboard_path
    academic = @user_cca.present? && current_user.academic_accesses.any?
    staff = current_user.user_type == UserType::STAFF && current_user.staff_accesses.any?
    if can?(:read, :global_manager_dashboard)
      global_manager_dashboard_index_path
    elsif staff || academic
      "/dashboard/#{current_user.user_type}"
    else
      '/dashboard/none'
    end
  end
end
