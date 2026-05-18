# frozen_string_literal: true

# Sysadmin only CCA management screens.
#
# `#index` sets up whichever one of the five tabs is active, based on
# `@active_tab`: CCAs list (Ransack search/sort/filter + Pagy), Upload
# CCAs, Create CCA, Manage CCA Memberships, and Team Roles.
#
# `#show` is the per CCA admin view showing members, budgets, and role
# assignments in modal sections.
#
# `#bulk_update` (POST) saves the per CCA member and role changes in a
# single transaction so partial saves cannot happen.
#
# `#destroy` soft deletes a CCA, revokes its members, soft deletes its
# budgets, and auto withdraws any in progress purchases. Mirrors the
# logic in CcasController#destroy and wraps everything in one
# transaction.
class ManageCcasController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!
  before_action :set_cca, only: %i[show edit update destroy]

  # GET /manage_ccas. Branches on the active tab so each one builds its
  # own Ransack query, sort defaults, and filter list independently.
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

    when 'ccas-upload'
      
    when 'ccas-create'
      @cca = Cca.new
      @recent_ccas = Cca.active.order('created_at DESC').limit(3)
      
    when 'cca-members'
      if params[:cca_lookup].present?
        @searched_cca = Cca.active.where("LOWER(title) = ?", params[:cca_lookup].strip.downcase).first
        if @searched_cca
          @active_memberships = @searched_cca.academic_accesses
                                             .active
                                             .includes(:user, :team_role)
                                             .joins(:user)
                                             .order('users.surname ASC')

          # if a basic student role doesn't exist, make it
          create_student_role
          @available_roles = TeamRole.active.order(:role_name)
          
          # for the add member search
          if params[:user_search].present?
            user_search = params[:user_search].strip.downcase
            @user_results = User.active
                                .where.not(id: @active_memberships.pluck(:user_id))
                                .where(user_type: UserType::ACADEMIC)
                                .where(
                                  "username ILIKE :search OR email ILIKE :search OR first_name ILIKE :search OR surname ILIKE :search OR first_name || ' ' || surname ILIKE :search", 
                                  search: "%#{user_search}%"
                                )
          end
        else
          @search_error = "No active CCA found for '#{params[:cca_lookup]}'."
        end
      end

    when 'team-roles'
      set_roles_search
      
      create_student_role

      @q = TeamRole.active
                   .ransack(global_search_params)
      @q.sorts = 'role_name asc' if @q.sorts.empty?
      @pagy, @team_roles = pagy(@q.result, limit: result_limit)

      set_roles_filters
    end

    # when deleting the only item on a page, redirect to the previous page to avoid issues
    paginated_collection = @ccas || @team_roles
    if @pagy && paginated_collection.empty? && @pagy.count.positive? && @pagy.page > 1
      redirect_to manage_ccas_path(list_params.merge(page: @pagy.last)) and return
    end
  end

  # GET /manage_ccas/:id. Loads the CCA with its members and budgets. 
  # The modal itself is rendered via a turbo frame from the index page.
  def show; end

  # GET /manage_ccas/:id/edit. Renders the inline edit modal for a CCA's
  # title, description, and risk assessment URL.
  def edit
    authorize! :edit, Cca
  end

  # PATCH /manage_ccas/:id. Saves the CCA's editable fields. Redirects
  # back to the list on success, re-renders the edit form with errors
  # on failure.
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

  # POST /manage_ccas/bulk_update. Saves a batch of member and role
  # changes from the manage members modal. Adds new accesses, revokes
  # removed ones, and updates changed roles inside one transaction.
  def bulk_update
    authorize! :manage, Cca
    cca = Cca.find(params[:cca_id])

    ActiveRecord::Base.transaction do
      if params[:remove_access_ids].present?
        cca.academic_accesses.where(id: params[:remove_access_ids]).each(&:destroy!)
      end

      if params[:role_updates].present?
        params[:role_updates].each do |access_id, data|
          next if params[:remove_access_ids]&.include?(access_id)

          access = cca.academic_accesses.find_by(id: access_id)
          next if access.nil?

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

      # add new users and assign their roles
      if params[:add_user_ids].present? && params[:new_members].present?
        params[:add_user_ids].each do |user_id|
          data = params[:new_members][user_id]
          next if data.blank?

          # grab role data from params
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

    redirect_to manage_ccas_path(cca_lookup: cca.title, tab: 'cca-members'), 
                notice: I18n.t('ccas.membership.success')
  end

  def new_role
    @user = User.find(params[:user_id])
    @target_id = @user.id
    @target_type = 'new'
    @available_roles = TeamRole.active.order(:role_name)
    render layout: false
  end

  def edit_role
    @access = AcademicAccess.find(params[:id])
    @target_id = @access.id
    @target_type = 'existing'
    @available_roles = TeamRole.active.order(:role_name)
    render layout: false
  end

  # POST /manage_ccas. Creates a new CCA with the supplied title,
  # description, and risk assessment URL. Falls back to re-rendering the
  # create tab with errors if validation fails.
  def create
    authorize! :create, Cca

    @cca = Cca.new(cca_params)
    
    if @cca.save
      if params[:commit_action] == 'assign-members'
        redirect_to manage_ccas_path(tab: 'cca-members', cca_lookup: @cca.title),
                    notice: I18n.t('ccas.create.success'),
                    status: :see_other
      else
        redirect_to manage_ccas_path(tab: 'ccas-create'),
                    notice: I18n.t('ccas.create.success'),
                    status: :see_other
      end
    else
      redirect_to manage_ccas_path(tab: 'ccas-create'),
                  alert: I18n.t('ccas.create.failed'),
                  status: :see_other
    end
  end

  # DELETE /manage_ccas/:id. Same applied logic as CcasController#destroy:
  # revoke members, soft delete budgets, auto withdraw active purchases,
  # then soft delete the CCA. All inside one transaction so a partial
  # state cannot stick.
  def destroy
    authorize! :destroy, Cca

    Cca.transaction do
      Budget.active.where(cca_id: @cca.id).find_each(&:destroy!)
      AcademicAccess.active.where(cca_id: @cca.id).find_each(&:destroy!)

      Purchase.where(cca_id: @cca.id).find_each do |purchase|
        next unless purchase.current_stage.in?(Purchase.withdrawable_statuses) && 
                    purchase.current_step&.reviewer_action != ReviewerAction::WITHDRAW && 
                    purchase.current_step&.reviewer_action != ReviewerAction::DECLINE

        purchase.withdraw!(user: current_user)
      end

      @cca.destroy!
    end

    redirect_to manage_ccas_path(list_params), notice: I18n.t('ccas.delete.success')
  end

  def import_example
    send_file 'public/cca-import-sheets/example.xlsx',
              type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  end

  def import_template
    send_file 'public/cca-import-sheets/template.xlsx',
              type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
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

  # team roles tab
  def set_roles_search
    @searches = [:role_name_cont]
    @search_placeholder = 'Search role name...'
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

  # roles tab
  def set_roles_filters
    @filters = [
      {
        label: 'Role Type',
        type: :select,
        attribute: :role_type_in,
        leave_format: true,
        collection: RoleTypeAcademic::VALUES.map { |type| [RoleTypeAcademic.humanise(type), type] }
      },
      {
        label: 'Usage Count',
        type: :range,
        attribute: :usage_count
      },
      {
        label: 'Date Created',
        type: :date_range,
        attribute: :role_created_at_date
      }
    ]
    @sorts = [
      ['Role Name (A-Z)', 'role_name asc'],
      ['Role Name (Z-A)', 'role_name desc'],
      ['Usage Count (Low to High)', 'usage_count asc'],
      ['Usage Count (High to Low)', 'usage_count desc'],
      ['Recently Updated', 'updated_at desc'],
      ['Oldest Updated', 'updated_at asc'],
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

  def create_student_role
    @student_role_id = TeamRole.active
                              .where(role_type: RoleTypeAcademic::STUDENT)
                              .where(role_name: 'Student')
                              .first&.id
    if not @student_role_id.present?
      student_role = TeamRole.create!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
      @student_role_id = student_role.id
    end
  end

  helper_method :list_params
end