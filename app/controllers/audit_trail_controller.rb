class AuditTrailController < ApplicationController
  def index
    if can?(:read, :audit_trail)
      # the time unit should be based on the timestamps of all the data as that defines the bounds
      timestamps = AuditLog.pluck("MIN(occurred_at)", "MAX(occurred_at)").first
      get_time_unit(timestamps.first, timestamps.last)

      # ransacking
      set_searches
      set_sorts
      set_filters
      aligned_params = align_ransack_dates!(global_search_params, @time_unit)
      @q = AuditLog.ransack(aligned_params)
      @q.sorts = @sorts[0][1] if @q.sorts.empty?
      @logs = @q.result
      result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
      @pagy, @logs = pagy(@logs, limit: result_limit)

      #   timeline

      # get the timeline counts, but filtered by the filters
      # the timeline should not filter itself so we don't start an infiniloop
      timeline_params = aligned_params.except(
        :occurred_at_gteq, :occurred_at_lteq,
        "occurred_at_gteq", "occurred_at_lteq"
      )
      timeline_base_query = AuditLog.ransack(timeline_params).result
      if timeline_base_query.count > 0

        timeline_data = timeline_base_query.reorder(nil).group("DATE_TRUNC('#{@time_unit}', occurred_at)").count
        @chart_data = timeline_data.map { |date, count| [date.to_time, count] }
      else
        @chart_data = []
      end
      # no matter what, we want the bounds of the timeline to be the bounds of the entire dataset
      full_timeline_count = AuditLog.group("DATE_TRUNC('#{@time_unit}', occurred_at)").count
      @initial_timestamps = [1.year.ago, Time.current]
      unless full_timeline_count.empty?
        @initial_timestamps = [full_timeline_count.keys.sort.first - 1.public_send(@time_unit), Time.current]
      end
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

  def align_ransack_dates!(q_params, unit)
    if q_params[:occurred_at_gteq].present?
      start_time = Time.zone.parse(q_params[:occurred_at_gteq])

      q_params[:occurred_at_gteq] = start_time.public_send("end_of_#{unit}")
    end

    if q_params[:occurred_at_lteq].present?
      end_time = Time.zone.parse(q_params[:occurred_at_lteq])

      q_params[:occurred_at_lteq] = end_time.public_send("end_of_#{unit}")
    end
    q_params
  end

  def get_time_unit(start_time, end_time)
    duration = ActiveSupport::Duration.build(end_time - start_time)
    @time_unit = "hour"
    if duration.in_hours < 48
      @time_unit = "hour"
    else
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
    end
  end
end

