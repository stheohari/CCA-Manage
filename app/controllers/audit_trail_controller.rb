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

      #   timeline
      timestamps = AuditLog.pluck("MIN(occurred_at)", "MAX(occurred_at)").first
      duration = ActiveSupport::Duration.build(timestamps.last - timestamps.first)
      @time_unit = "day"
      if duration.in_days < 75
        @time_unit = "day"
      else
        if duration.in_weeks < 50
          @time_unit = "week"
        else
          if duration.in_months < 30
            @time_unit = "month"
          else
            @time_unit = "year"
          end
        end
      end
      @timeline_data = AuditLog.group("DATE_TRUNC('#{@time_unit}', occurred_at)").count
      @chart_data = @timeline_data.map { |date, count| [date.to_time.to_i * 1000, count] }
      @initial_timestamps = [@timeline_data.keys.sort.first, timestamps.last]
    else
      raise CanCan::AccessDenied.new(
        'You are not authorized to access this page.', :read, :audit_trail
      )
    end
  end

  def set_filters
    @filters = [
      {
        label: 'Resource',
        type: :select,
        attribute: :with_primary_associated,
        collection: [
          ['CCA', 'cca'],
          ['User', 'user'],
          ['Role', 'role'],
          ['Supplier', 'supplier'],
          ['Purchase', 'purchase'],
          ['Item', 'item'],
          ['Category', 'category'],
          ['Notification', 'notification'],
          ['Training', 'training'],
        ]
      },
      {
        label: 'Context',
        type: :select,
        attribute: :with_secondary_associated,
        collection: [
          ['CCA', 'cca'],
          ['User', 'user'],
          ['Role', 'role'],
          ['Supplier', 'supplier'],
          ['Purchase', 'purchase'],
          ['Item', 'item'],
          ['Category', 'category'],
          ['Notification', 'notification'],
          ['Training', 'training'],
        ]
      }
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
    @search_placeholder = 'Search Action, Actor...'
  end

end