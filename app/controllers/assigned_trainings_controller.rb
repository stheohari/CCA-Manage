# frozen_string_literal: true

# Assign training to students and mark completion (REQ-32, REQ-33).
# Safety team marks safety training. Administrative staff mark finance training.
class AssignedTrainingsController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!

  before_action :set_assigned_training, only: %i[show edit mark_complete destroy]

  # GET assigned_trainings
  def index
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
      @trainings = @q.result
      @pagy, @trainings = pagy(@trainings, limit: result_limit)

      set_complete_training_filters

    when 'view-untrained'
      set_user_training_search

      @q = AssignedTraining.active
                           .pending
                           .includes(:training_module, :user, :creator, :marker)
                           .ransack(global_search_params)
      @q.sorts = 'created_at desc' if @q.sorts.empty?
      @trainings = @q.result
      @pagy, @trainings = pagy(@trainings, limit: result_limit)

      set_incomplete_training_filters
    
    when 'assign'
      @assigned_training = AssignedTraining.new

    when 'modules'
      set_module_search

      @q = TrainingModule.active
                         .ransack(global_search_params)
      @q.sorts = 'title asc' if @q.sorts.empty?
      @modules = @q.result
      @pagy, @modules = pagy(@modules, limit: result_limit)

      set_module_filters
    end

    authorize! :read, AssignedTraining
  end

  def show; end

  def edit; end

  def new
    @assigned_training = @user.assigned_trainings.build
    authorize! :create, @assigned_training
    @available_modules = available_training_modules
  end

  def create
    @assigned_training = @user.assigned_trainings.build(assigned_training_params)
    @assigned_training.creator = current_user
    authorize! :create, @assigned_training

    if @assigned_training.save
      redirect_to user_assigned_trainings_path(@user), notice: 'Training assigned.'
    else
      @available_modules = available_training_modules
      render :new, status: :unprocessable_content
    end
  end

  def mark_complete
    authorize! :mark_complete, @assigned_training
    @assigned_training.mark_complete!(marked_by: current_user)
    redirect_to assigned_trainings_path(list_params), 
                notice: 'Training marked as complete.'
  end

  def destroy
    authorize! :destroy, @assigned_training
    @assigned_training.destroy!
    redirect_to assigned_trainings_path(list_params),
                notice: I18n.t('delete.success'),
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
    params.expect(assigned_training: %i[:training_id :user_id])
  end

  def available_training_modules
    already_assigned = @user.assigned_trainings.active.pluck(:training_id)
    TrainingModule.active.where.not(id: already_assigned).order(:title)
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
    @searches = [:user_first_name_or_user_surname_or_marker_first_name_or_user_surname_cont]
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
        attribute: :training_module_training_type_eq,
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
        attribute: :training_module_training_type_eq,
        leave_format: true,
        collection: TrainingType::VALUES.map { |type| [TrainingType.humanise(type), type] }
      },
      {
        label: 'Date Created',
        type: :date_range,
        attribute: :created_at_date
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
        attribute: :training_type_eq,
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
        attribute: :created_at_date
      }
    ]
    @sorts = [
      ['Module Title (A-Z)', 'title asc'],
      ['Module Title (Z-A)', 'title desc'],
      ['Training Type (A-Z)', 'training_type asc'],
      ['Training Type (Z-A)', 'training_type desc'],
      ['Trained Users (Low to High)', 'created_at asc'],
      ['Trained Users (High to Low)', 'created_at desc'],
      ['Recently Created', 'created_at desc'],
      ['Oldest Created', 'created_at asc'],
      ['Recently Updated', 'updated_at desc'],
      ['Oldest Updated', 'updated_at asc']
    ]
  end

  def list_params
    {
      q: params[:q]&.to_unsafe_h,
      page: params[:page]
    }.compact_blank
  end

  helper_method :list_params
end
