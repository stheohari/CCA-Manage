module FilterPartialHelper
  # helper to reduce length of code + redundant code
  def get_active_sort_key(q_s)
    q_s ? "#{q_s.name} #{q_s.dir}" : 'updated_at desc'
  end

  # makes sure sorting doesn't erase filters/searches
  def keep_filters_on_sort(q)
    active_sort_key = get_active_sort_key(q.sorts.first)
    hidden_field_tag 'q[s]', active_sort_key, id: 'sort-input'
  end

  # adds a label to the sort dropdown button - runs on refresh
  def current_sort_label(q, sorts)
    active_sort_key = get_active_sort_key(q.sorts.first)
    active_sort = sorts.find { |_, sort_key| sort_key.to_s == active_sort_key }
    active_sort ? "Sort: #{active_sort[0]}" : "Sort: Newest"
  end

  # highlights current sort on dropdown list - runs on refresh
  def toggle_current(q, sort_key)
    active_sort_key = get_active_sort_key(q.sorts.first)
    is_active = (sort_key.to_s == active_sort_key)
    is_active ? 'dropdown-item sort-btn active' : 'dropdown-item sort-btn'
  end
end
