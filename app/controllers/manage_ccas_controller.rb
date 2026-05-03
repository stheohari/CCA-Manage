# frozen_string_literal: true

# TODO show modal
# TODO create cca
# TODO cca members

class ManageCcasController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!
  before_action :set_cca, only: %i[show edit update destroy]

  def index
    authorize! :manage, Cca

    result_limit = persist_page_result_limit
    return unless result_limit.present?

    case @active_tab
    when 'ccas'
      set_ccas_search

      @q = Cca.active
              .includes(:academic_accesses, purchases: :current_step)
              .ransack(global_search_params)
      @q.sorts = 'title asc' if @q.sorts.empty?
      @pagy, @ccas = pagy(@q.result, limit: result_limit)

      set_ccas_filters

    when 'ccas-inactive'
      set_ccas_search

      @q = Cca.discarded
              .includes(purchases: :current_step)
              .ransack(global_search_params)
      @q.sorts = 'title asc' if @q.sorts.empty?
      @pagy, @ccas = pagy(@q.result, limit: result_limit)

      set_ccas_inactive_filters

    when 'ccas-upload'
      
    when 'ccas-create'
      
    when 'cca-members'
      if params[:cca_lookup].present?
        @searched_cca = Cca.where("LOWER(title) = ?", params[:cca_lookup].strip.downcase).first
        if @searched_cca
          @active_memberships = @searched_cca.academic_accesses.active.includes(:user, :team_role)
          @available_roles = TeamRole.active.order(:role_name)
          @student_role_id = TeamRole.active
                                     .where(role_type: RoleTypeAcademic::STUDENT)
                                     .where("role_name ILIKE ?", "%student%")
                                     .first&.id
          
          # For the "Add Member" search
          if params[:user_search].present?
            @user_results = User.active
                                .where.not(id: @active_memberships.pluck(:user_id))
                                .where(user_type: UserType::ACADEMIC)
                                .where("username ILIKE ? OR email ILIKE ?", "%#{params[:user_search]}%", "%#{params[:user_search]}%")
                                .limit(5)
          end
        else
          @search_error = "No CCA found for '#{params[:cca_lookup]}'."
        end
      end
    end

    # when deleting the only item on a page, redirect to the previous page to avoid issues
    if @pagy && @ccas.empty? && @pagy.count.positive? && @pagy.page > 1
      redirect_to manage_ccas_path(list_params.merge(page: @pagy.last)) and return
    end
  end

  def show; end

  def edit
    authorize! :edit, Cca
  end

  def update
    authorize! :edit, Cca
    
    if @cca.update(cca_params)
      redirect_to manage_ccas_path(list_params), 
                  notice: I18n.t('ccas.update.success'),
                  status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # POST method
  def bulk_update
    authorize! :manage, Cca
    cca = Cca.find(params[:cca_id])

    ActiveRecord::Base.transaction do
      # 1. Handle Revocations
      if params[:remove_access_ids].present?
        AcademicAccess.where(id: params[:remove_access_ids]).each(&:destroy!)
      end

      # 2. Handle Existing Member Updates
      if params[:role_updates].present?
        params[:role_updates].each do |access_id, data|
          next if params[:remove_access_ids]&.include?(access_id)
          
          access = AcademicAccess.find(access_id)
          
          # Use string keys based on your console log
          role_id     = data["role_id"]
          custom_name = data["new_role_name"]
          custom_type = data["new_role_type"]

          if custom_name.present? && custom_type.present?
            new_role = TeamRole.create!(role_name: custom_name, role_type: custom_type)
            access.update!(team_role_id: new_role.id)
          elsif role_id.present? && role_id.to_i != access.team_role_id
            access.update!(team_role_id: role_id)
          end
        end
      end

      # 3. Handle New Members
      if params[:add_user_ids].present? && params[:new_members].present?
        params[:add_user_ids].each do |user_id|
          data = params[:new_members][user_id]
          next if data.blank?

          role_id     = data["role_id"]
          custom_name = data["new_role_name"]
          custom_type = data["new_role_type"]

          if custom_name.present? && custom_type.present?
            new_role = TeamRole.create!(role_name: custom_name, role_type: custom_type)
            role_id = new_role.id
          end

          if role_id.present?
            AcademicAccess.create!(
              cca: cca,
              user_id: user_id,
              team_role_id: role_id,
              assigned_by: current_user
            )
          end
        end
      end
    end

    redirect_to manage_ccas_path(cca_lookup: cca.title, tab: 'cca-members'), notice: "Changes saved."
  end

  def new_role
    @user = User.find(params[:user_id])
    @target_id = @user.id
    @target_type = 'new'
    @available_roles = TeamRole.active.order(:role_name)
    render layout: false
  end

  # GET /manage_ccas/:id/edit_role
  def edit_role
    @access = AcademicAccess.find(params[:id])
    @target_id = @access.id
    @target_type = 'existing'
    @available_roles = TeamRole.active.order(:role_name)
    render layout: false
  end

  def destroy
    authorize! :destroy, Cca

    # find all the academic accesses for that CCA
    cca_members = AcademicAccess.active.where(cca_id: @cca.id)
    cca_members.each do |member|
      member.destroy!
    end

    # find all the budgets for that CCA
    budgets = Budget.active.where(cca_id: @cca.id)
    budgets.each do |budget|
      budget.destroy!
    end

    # only then destroy the CCA
    @cca.destroy!
    redirect_to manage_ccas_path(list_params),
                notice: I18n.t('ccas.delete.success'),
                status: :see_other
  end

  private

  def set_cca
    @cca = Cca.find(params.expect(:id))
  end

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end

  # funky session stuff for pages with tabs that have filters within the tabs
  def persist_page_result_limit
    # delete existing session if not coming from other tab on manage ccas page
    if request.referer.blank? || !request.referer.include?(manage_ccas_path)
      session.delete(:ccas_active_tab)
      session.delete(:ccas_per_page)
    end

    # get active tab
    session[:ccas_active_tab] = params[:tab] if params[:tab].present?
    @active_tab = params[:tab] || session[:ccas_active_tab] || 'ccas'
    
    # get result limit 
    session[:ccas_per_page] = params[:per_page] if params[:per_page].present?
    @per_page = session[:ccas_per_page] || 10

    # frankenstein the url back together
    if params[:tab].blank? || params[:per_page].blank?
      redirect_to request.query_parameters.merge(tab: @active_tab, per_page: @per_page)
      return nil
    end

    # finally, get the limit
    return limit = @per_page.to_i.clamp(5, 50)
  end

  # ccas tab
  def set_ccas_search
    @searches = [:title_cont]
    @search_placeholder = 'Search CCA title...'
  end

  # ccas tab
  def set_ccas_filters
    @filters = [
      {
        label: 'Member Count',
        type: :range,
        attribute: :total_members
      },
      {
        label: 'Total Requests',
        type: :range,
        attribute: :total_requests
      },
      {
        label: 'Date Created',
        type: :date_range,
        attribute: :cca_created_at_date
      }
    ]
    @sorts = [
      ['CCA Title (A-Z)', 'title asc'],
      ['CCA Title (Z-A)', 'title desc'],
      ['Member Count (Low to High)', 'total_members asc'],
      ['Member Count (High to Low)', 'total_members desc'],
      ['Total Requests (Low to High)', 'total_requests asc'],
      ['Total Requests (High to Low)', 'total_requests desc'],
      ['Recently Updated', 'updated_at desc'],
      ['Oldest Updated', 'updated_at asc'],
      ['Recently Created', 'created_at desc'],
      ['Oldest Created', 'created_at asc']
    ]
  end

  # inactive ccas tab
  def set_ccas_inactive_filters
    @filters = [
      {
        label: 'Date Discarded',
        type: :date_range,
        attribute: :cca_discarded_at_date
      }
    ]
    @sorts = [
      ['CCA Title (A-Z)', 'title asc'],
      ['CCA Title (Z-A)', 'title desc'],
      ['Member Count (Low to High)', 'total_members asc'],
      ['Member Count (High to Low)', 'total_members desc'],
      ['Total Requests (Low to High)', 'total_requests asc'],
      ['Total Requests (High to Low)', 'total_requests desc'],
      ['Recently Discarded', 'discarded_at desc'],
      ['Oldest Discarded', 'discarded_at asc'],
      ['Recently Created', 'created_at desc'],
      ['Oldest Created', 'created_at asc']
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