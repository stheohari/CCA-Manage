# frozen_string_literal: true

# Helpers for the shared filter/sort/search partials used on
# every paginated index page (suppliers, items, purchases,
# users, manage CCAs, assigned trainings).
#
# Keeps the Ransack query string consistent across sort clicks,
# filter changes, and search submissions so a user does not
# lose their filters when they change the sort.
module FilterPartialHelper
  # helper to reduce length of code + redundant code
  def get_active_sort_key(q_s)
    q_s ? "#{q_s.name} #{q_s.dir}" : ''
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
    active_sort ? "Sort: #{active_sort[0]}" : ''
  end

  # highlights current sort on dropdown list - runs on refresh
  def toggle_current(q, sort_key)
    active_sort_key = get_active_sort_key(q.sorts.first)
    is_active = (sort_key.to_s == active_sort_key)
    is_active ? 'dropdown-item sort-btn active' : 'dropdown-item sort-btn'
  end

  # returns a list of currently active filters
  def get_active_filters(_q)
    parameters = params[:q]
    return if parameters.blank?

    params_list = []

    parameters.to_unsafe_h.each do |param, val|
      next if val.blank? || param.in?(%w(s search_query occurred_at_gteq occurred_at_lteq))
      if val.is_a?(String) && val.strip.start_with?('[') && val.strip.end_with?(']')
        begin
          val = JSON.parse(val)
        rescue JSON::ParserError
          #all goodskis nothing to worry about
        end
      end
      if val.is_a?(Array)
        val.flatten.uniq.reject(&:blank?).each do |unique_val|
          params_list.append([param, unique_val])
        end
      else
        params_list.append([param, val])
      end
    end
    params_list
  end

  # creates a new URL with the specified filter removed
  def remove_filter_path(attribute, val_to_remove)
    # create a safe (using deep duplication) copy of the parameters
    new_params = request.query_parameters.deep_dup

    if new_params[:q].present?
      # multiselect checkboxes vs boolean/range inputs
      if new_params[:q][attribute].is_a?(Array)
        new_params[:q][attribute].delete(val_to_remove.to_s)
        # delete array if it is empty, so ?q[attr][]= isn't left in the URL
        new_params[:q].delete(attribute) if new_params[:q][attribute].empty?
      else
        new_params[:q].delete(attribute)
      end
    end

    # rebuild the URL
    "#{request.path}?#{new_params.to_query}"
  end

  # for highlighting the active pagy result limit
  def get_active_limit(value)
    params[:per_page].to_i == value || (params[:per_page].blank? && value == 10)
  end

  # maps filter attributes to their category names (used for filter badges)
  def attr_to_label(attribute)

    case attribute
    when /trace_(.*)_eq/
      traced_effect = $1
      "Tracing #{traced_effect.titleize} ID: "
    when 'with_primary_associated'
      'Resource: '
    when 'with_secondary_associated'
      'Context: '
    when 'unit_cost_gteq'
      'Unit Cost >= £'
    when 'unit_cost_lteq'
      'Unit Cost <= £'
    when 'total_cost_gteq'
      'Total Cost >= £'
    when 'total_cost_lteq'
      'Total Cost <= £'
    when 'total_trained_gteq'
      'Trained Users >= '
    when 'total_trained_lteq'
      'Trained Users <= '
    when 'total_members_gteq'
      'Total Members >= '
    when 'total_members_lteq'
      'Total Members <= '
    when 'total_requests_gteq'
      'Total Requests >= '
    when 'total_requests_lteq'
      'Total Requests <= '
    when 'usage_count_gteq'
      'Usage Count >= '
    when 'usage_count_lteq'
      'Usage Count <= '

    when 'created_at_date_gteq'
      'Submit After '
    when 'created_at_date_lteq'
      'Submit Before '
    when 'user_created_at_date_gteq', 'cca_created_at_date_gteq', 'created_date_gteq', 'role_created_at_date_gteq', 'supplier_created_at_date_gteq'
      'Created After '
    when 'user_created_at_date_lteq', 'cca_created_at_date_lteq', 'created_date_lteq', 'role_created_at_date_lteq', 'supplier_created_at_date_lteq'
      'Created Before '
    when 'user_updated_at_date_gteq', 'cca_updated_at_date_gteq'
      'Updated After '
    when 'user_updated_at_date_lteq', 'cca_updated_at_date_lteq'
      'Updated Before '
    when 'user_discarded_at_date_gteq'
      'Deactivated After '
    when 'user_discarded_at_date_lteq'
      'Deactivated Before '
    when 'completed_at_date_gteq'
      'Completed After '
    when 'completed_at_date_lteq'
      'Completed Before '
    when 'allocated_at_date_gteq'
      'Allocated After '
    when 'allocated_at_date_lteq'
      'Allocated Before '

    when 'purchase_current_step_stage_eq', 'current_step_stage_eq'
      'Approval Stage = '
    when 'training_module_title_in'
      'Module Title = '
    when 'training_module_training_type_in', 'training_type_in'
      'Training Type = '
    when 'active_staff_accesses_role_in'
      'Staff Role = '
    when 'user_type_in'
      'User Type = '
    when 'role_type_in'
      'Role Type = '
    when 'active_item_categories_category_in', 'active_items_item_categories_category_in'
      'Category = '
    when 'purchase_supplier_trusted_eq', 'trusted_eq', 'supplier_trusted_eq'
      'Trusted Supplier = '
    when 'purchase_cca_title_in', 'cca_title_in'
      'Purchased By = '
    when 'current_step_computed_status_in'
      'Status = '
    when 'active_academic_accesses_cca_title_in'
      'CCA = '

    else
      "label unset for #{attribute}, update helper"
    end
  end

  # humanises the complex filtering values for computed_status
  def humanise_computed_status_value(value)
    case value

    when 'pending_review'
      'Review Pending'
    when 'request_more_info'
      'Changes Required'
    when 'decline'
      'Request Declined'
    when 'approved_status'
      'Order Approved'
    when 'placed_status'
      'Order Placed'
    else
      "label unset for #{value}, update helper"
    end
  end
end
