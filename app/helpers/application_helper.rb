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
end
