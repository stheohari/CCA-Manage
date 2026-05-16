class AuditTrailController < ApplicationController
  def index
    if can?(:read, :audit_trail)
      set_searches
      set_sorts
      set_filters
      @q = AuditLog.ransack(global_search_params)
      @q.sorts = @sorts[0][1] if @q.sorts.empty?
      @logs = @q.result
      result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
      @pagy, @logs = pagy(@logs, limit: result_limit)

    else
      raise CanCan::AccessDenied.new(
        'You are not authorized to access this page.', :read, :audit_trail
      )
    end
  end

  def set_filters
    @filters =
      [
      ]

  end

  def set_sorts
    @sorts =
      [
        ['Recent', 'occurred_at desc'],
        ['Oldest', 'occurred_at asc'],
        ['Priority (Low to High)', 'importance_order asc'],
        ['Priority (High to Low)', 'importance_order desc'],
      ]

  end

  def set_searches
    @searches = [:description_or_actor_name_cont]
    @search_placeholder = 'Search description...'
  end

end