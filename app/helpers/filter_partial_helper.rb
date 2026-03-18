module FilterPartialHelper
  # ensures that searching/filtering doesn't remove the currently chosen sort
  def keep_sort_on_search
    return unless params.dig(:q, :s).present?
    hidden_field_tag 'q[s]', params.dig(:q, :s)
  end

  # adds a label to the sort dropdown button
  def current_sort_label(q, sorts)
    active_sort_key = q.sorts.first&.name + ' ' + q.sorts.first&.dir
    active_sort = sorts.find { |_, sort_key| sort_key.to_s == active_sort_key }
    active_sort ? "Sort: #{active_sort[0]}" : "Sort: Newest"
  end

  # highlights the currently active sort in the dropdown menu
  def highlight_sort(q, sort_key)
    active_sort_key = q.sorts.first&.name + ' ' + q.sorts.first&.dir
    is_active = (sort_key.to_s == active_sort_key)
    is_active ? 'dropdown-item active' : 'dropdown-item'
  end

  # merges params for the link so that sort doesn't get overwritten by filters/searches
  def get_sort_url(sort_key)
    url_for(request.params.deep_merge(q: { s: sort_key }))
  end
end