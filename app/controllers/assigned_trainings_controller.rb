# frozen_string_literal: true

# Assign training to students and mark completion (REQ-32, REQ-33).
# Safety team marks safety training. Administrative staff mark finance training.
class AssignedTrainingsController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!
  before_action :set_assigned_training, only: %i[show edit mark_complete destroy]

  # GET assigned_trainings
  def index
    authorize! :read, AssignedTraining

    result_limit = persist_page_result_limit
    return unless result_limit.present?

    case @active_tab
    when 'view-trained'
      set_user_training_search

      @q = AssignedTraining.active
                           .completed
                           .includes(:training_module, :user, :creator, :marker)
                           .ransack(global_search_params)
      @q.sorts = 'completed_at desc' if @q.sorts.empty?
      @pagy, @trainings = pagy(@q.result, limit: result_limit)

      set_complete_training_filters

    when 'view-untrained'
      set_user_training_search

      @q = AssignedTraining.active
                           .pending
                           .includes(:training_module, :user, :creator, :marker)
                           .ransack(global_search_params)
      @q.sorts = 'created_at desc' if @q.sorts.empty?
      @pagy, @trainings = pagy(@q.result, limit: result_limit)

      set_incomplete_training_filters
    
    when 'assign'
      @assigned_training = AssignedTraining.new

      if params[:user_lookup].present?
        @searched_user = User.find_by(username: params[:user_lookup].strip.downcase) || User.find_by(email: params[:user_lookup].strip.downcase)

        if @searched_user
          @existing_trainings = @searched_user.assigned_trainings.active
          @available_modules = available_training_modules(@searched_user)
          @only_safety = StaffAccess.where(
            user_id: current_user.id, 
            role: [RoleMee::CCA_TECHNICIAN, RoleMee::ADMIN_TEAM]
          ).none?
        else
          @search_error = "No user found for '#{params[:user_lookup]}'."
        end
      end

    when 'modules'
      set_module_search

      @q = TrainingModule.active
                         .ransack(global_search_params)
      @q.sorts = 'title asc' if @q.sorts.empty?
      @pagy, @modules = pagy(@q.result, limit: result_limit)

      set_module_filters
    end

    # when deleting the only item on a page, redirect to the previous page to avoid issues
    paginated_collection = @trainings || @modules
    if @pagy && paginated_collection&.empty? && @pagy.count.positive? && @pagy.page > 1
      redirect_to assigned_trainings_path(list_params.merge(page: @pagy.last)) and return
    end
  end

  def show; end

  def edit; end

  def create
    existing_training = AssignedTraining.find_by(
      training_id: assigned_training_params[:training_id],
      user_id: assigned_training_params[:user_id]
    )
    if existing_training.present?
      authorize! :mark_complete, existing_training

      # i did it like this because what if an admin removes the wrong training on
      # accident? trying to assign that training again will break everything
      existing_training.discarded_at = nil
      existing_training.created_at = Time.zone.now
      existing_training.updated_at = Time.zone.now
      existing_training.creator = current_user

      if params[:commit_type] == 'complete'
        existing_training.completed_at = Time.zone.now
        existing_training.marker = current_user
        notice = I18n.t('trainings.allocate_complete.success')
      else
        existing_training.completed_at = nil
        existing_training.marker = nil
        notice = I18n.t('trainings.allocate.success')
      end

      if existing_training.save
        redirect_to assigned_trainings_path(
          tab: 'assign', 
          user_lookup: existing_training.user.username
        ), notice: notice
      else
        redirect_to assigned_trainings_path(
          tab: 'assign', 
          user_lookup: existing_training.user.username
        ), alert: I18n.t('trainings.allocate.failed')
      end

    else
      @assigned_training = AssignedTraining.new(assigned_training_params)
      @assigned_training.creator = current_user
      authorize! :mark_complete, @assigned_training

      if @assigned_training.save
        if params[:commit_type] == 'complete'
          @assigned_training.mark_complete!(marked_by: current_user)
          notice = I18n.t('trainings.allocate_complete.success')
        else
          notice = I18n.t('trainings.allocate.success')
        end
        
        redirect_to assigned_trainings_path(
          tab: 'assign', 
          user_lookup: @assigned_training.user.username
        ), notice: notice
      else
        redirect_to assigned_trainings_path(
          tab: 'assign', 
          user_lookup: @assigned_training.user.username
        ), alert: I18n.t('trainings.allocate.failed')
      end
    end
  end

  def mark_complete
    authorize! :mark_complete, @assigned_training
    @assigned_training.mark_complete!(marked_by: current_user)
    redirect_to assigned_trainings_path(list_params), 
                notice: I18n.t('trainings.mark_complete.success')
  end

  def destroy
    authorize! :destroy, @assigned_training
    @assigned_training.destroy!
    redirect_to assigned_trainings_path(list_params),
                notice: I18n.t('trainings.delete.success'),
                status: :see_other
  end

  private

  def set_assigned_training
    @assigned_training = AssignedTraining.find_by!(
      training_id: params[:id], 
      user_id: params[:user_id]
    )
  end

  def assigned_training_params
    params.expect(assigned_training: %i[training_id user_id])
  end

  def available_training_modules(user)
    already_assigned = user.assigned_trainings
                           .active
                           .pluck(:training_id)
    TrainingModule.active
                  .where.not(id: already_assigned)
                  .order(:title)
  end

  # funky session stuff for pages with tabs that have filters within the tabs
  def persist_page_result_limit
    # delete existing session if not coming from other tab on manage training page
    if request.referer.blank? || !request.referer.include?(assigned_trainings_path)
      session.delete(:training_active_tab)
      session.delete(:training_per_page)
    end

    # get active tab
    session[:training_active_tab] = params[:tab] if params[:tab].present?
    @active_tab = params[:tab] || session[:training_active_tab] || 'view-trained'
    
    # get result limit 
    session[:training_per_page] = params[:per_page] if params[:per_page].present?
    @per_page = session[:training_per_page] || 10

    # frankenstein the url back together
    if params[:tab].blank? || params[:per_page].blank?
      redirect_to request.query_parameters.merge(tab: @active_tab, per_page: @per_page)
      return nil
    end

    # finally, get the limit
    return limit = @per_page.to_i.clamp(5, 50)
  end

  # complete and incomplete training tabs
  def set_user_training_search
    @searches = [:user_full_name_or_user_username_or_marker_full_name_or_marker_username_cont]
    @search_placeholder = 'Search trainee or marker...'
  end

  # training module tab
  def set_module_search
    @searches = [:title_or_description_cont]
    @search_placeholder = 'Search module title/desc...'
  end

  # completed trainings tab
  def set_complete_training_filters
    @filters = [
      {
        label: 'Module Title',
        type: :select,
        attribute: :training_module_title_in,
        collection: TrainingModule.active.distinct.order(:title).pluck(:title)
      },
      {
        label: 'Training Type',
        type: :select,
        attribute: :training_module_training_type_in,
        leave_format: true,
        collection: TrainingType::VALUES.map { |type| [TrainingType.humanise(type), type] }
      },
      {
        label: 'Date Completed',
        type: :date_range,
        attribute: :completed_at_date
      }
    ]
    @sorts = [
      ['Recently Completed', 'completed_at desc'],
      ['Oldest Completed', 'completed_at asc'],
      ['Recently Allocated', 'created_at desc'],
      ['Oldest Allocated', 'created_at asc'],
      ['Module Title (A-Z)', 'training_module_title asc'],
      ['Module Title (Z-A)', 'training_module_title desc'],
      ['Trainee (A-Z)', 'user_surname asc'],
      ['Trainee (Z-A)', 'user_surname desc'],
      ['Marker (A-Z)', 'marker_surname asc'],
      ['Marker (Z-A)', 'marker_surname desc'],
      ['Allocator (A-Z)', 'creator_surname asc'],
      ['Allocator (Z-A)', 'creator_surname desc']
    ]
  end

  # pending trainings tab
  def set_incomplete_training_filters
    @filters = [
      {
        label: 'Module Title',
        type: :select,
        attribute: :training_module_title_in,
        collection: TrainingModule.active.distinct.order(:title).pluck(:title)
      },
      {
        label: 'Training Type',
        type: :select,
        attribute: :training_module_training_type_in,
        leave_format: true,
        collection: TrainingType::VALUES.map { |type| [TrainingType.humanise(type), type] }
      },
      {
        label: 'Date Allocated',
        type: :date_range,
        attribute: :allocated_at_date
      }
    ]
    @sorts = [
      ['Recently Allocated', 'created_at desc'],
      ['Oldest Allocated', 'created_at asc'],
      ['Module Title (A-Z)', 'training_module_title asc'],
      ['Module Title (Z-A)', 'training_module_title desc'],
      ['Trainee (A-Z)', 'user_surname asc'],
      ['Trainee (Z-A)', 'user_surname desc'],
      ['Allocator (A-Z)', 'creator_surname asc'],
      ['Allocator (Z-A)', 'creator_surname desc']
    ]
  end

  def set_module_filters
    @filters = [
      {
        label: 'Training Type',
        type: :select,
        attribute: :training_type_in,
        leave_format: true,
        collection: TrainingType::VALUES.map { |type| [TrainingType.humanise(type), type] }
      },
      {
        label: 'Trained Users',
        type: :range,
        attribute: :total_trained
      },
      {
        label: 'Date Created',
        type: :date_range,
        attribute: :created_date
      }
    ]
    @sorts = [
      ['Module Title (A-Z)', 'title asc'],
      ['Module Title (Z-A)', 'title desc'],
      ['Training Type (A-Z)', 'training_type asc'],
      ['Training Type (Z-A)', 'training_type desc'],
      ['Trained Users (Low to High)', 'total_trained asc'],
      ['Trained Users (High to Low)', 'total_trained desc'],
      ['Recently Created', 'created_at desc'],
      ['Oldest Created', 'created_at asc'],
      ['Recently Updated', 'updated_at desc'],
      ['Oldest Updated', 'updated_at asc']
    ]
  end

  def list_params
    {
      q: params[:q]&.to_unsafe_h,
      page: params[:page],
      tab: params[:tab] || @active_tab
    }.compact_blank
  end

  helper_method :list_params
end
