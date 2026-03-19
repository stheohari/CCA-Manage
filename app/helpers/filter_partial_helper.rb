module FilterPartialHelper
  def get_active_sort_key(q)
    key = q.sorts.first ? "#{q.sorts.first.name} #{q.sorts.first.dir}" : 'updated_at desc'
  end
  
  def keep_sort_on_search(q)
    active_sort_key = get_active_sort_key(q)
    hidden_field_tag 'q[s]', active_sort_key, id: 'sort-input'
  end

  # adds a label to the sort dropdown button
  def current_sort_label(q, sorts)
    active_sort_key = get_active_sort_key(q)
    active_sort = sorts.find { |_, sort_key| sort_key.to_s == active_sort_key }
    active_sort ? "Sort: #{active_sort[0]}" : "Sort: Newest"
  end

  # highlights the currently active sort in the dropdown menu
  def highlight_sort(q, sort_key)
    active_sort_key = get_active_sort_key(q)
    is_active = (sort_key.to_s == active_sort_key)
    is_active ? 'dropdown-item sort-btn active' : 'dropdown-item sort-btn'
  end
end