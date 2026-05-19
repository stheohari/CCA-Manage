# frozen_string_literal: true

# sysadmin-only user management screens.
#
# `#index` renders the manage users page, setting up whichever tab is
# active: the academics, staff, unset (no role yet), and deactivated
# user lists (each with Ransack search + Pagy pagination), plus the
# Create Users and Edit Staff Roles tabs (form / lookup, not lists).
# `#manual_create` looks up an identifier in LDAP and creates a User
# record if found, copying name and email from MUSE.
# `#destroy` soft-deletes a user after revoking their training
# assignments, staff accesses, and academic accesses.
# Runs inside a transaction so a connection drop cannot half-delete.
# `#reactivate` clears the `discarded_at` flag on previously
# soft-deleted user, restoring their account.
class UsersController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!
  before_action :set_user, only: %i[show edit update destroy reactivate]

  # GET /users. Branches on the active tab so each one builds its own
  # Ransack query, sort defaults, and filter list independently.
  def index
    authorize! :read, User

    result_limit = persist_page_result_limit
    return unless result_limit.present?

    case @active_tab
    when 'academics'
      set_searches

      @q = User.active
               .where(user_type: UserType::ACADEMIC)
               .includes(academic_accesses: :cca)
               .ransack(global_search_params)
      @q.sorts = 'username asc' if @q.sorts.empty?
      @pagy, @users = pagy(@q.result, limit: result_limit)

      set_filters('academics')
      set_sorts

    when 'staff'
      set_searches

      @q = User.active
               .where(user_type: UserType::STAFF)
               .includes(:staff_accesses)
               .ransack(global_search_params)
      @q.sorts = 'username asc' if @q.sorts.empty?
      @pagy, @users = pagy(@q.result, limit: result_limit)

      set_filters('staff')
      set_sorts

    when 'unset'
      set_searches

      @q = User.active
               .where(user_type: UserType::NONE)
               .ransack(global_search_params)
      @q.sorts = 'username asc' if @q.sorts.empty?
      @pagy, @users = pagy(@q.result, limit: result_limit)

      set_filters('unset')
      set_sorts

    when 'deactivated'
      set_searches

      @q = User.discarded
               .ransack(global_search_params)
      @q.sorts = 'username asc' if @q.sorts.empty?
      @pagy, @users = pagy(@q.result, limit: result_limit)

      set_filters('deactivated')
      set_sorts
    
    when 'create'
      @user = User.new

      if params[:user_lookup].present?
        @ldap_user = User.get_basic_ldap_user_info(params[:user_lookup])

        if @ldap_user
          @searched_user = User.find_by(username: @ldap_user[:username])
          @ldap_user_type = User.get_ldap_user_account_type(params[:user_lookup])
        else
          @search_error = "No UoS user found for '#{params[:user_lookup]}'."
        end
      end

    when 'staff-roles'
      if params[:user_lookup].present?
        searched_user = User.find_by(username: params[:user_lookup].strip.downcase) || 
                        User.find_by(email: params[:user_lookup].strip.downcase)

        if searched_user
          if searched_user.user_type == UserType::STAFF
            @staff_user = searched_user
            @existing_accesses = @staff_user.staff_accesses.active
            @available_accesses = available_staff_accesses(@staff_user)
          else
            @search_error = "Cannot allocate staff roles to non-staff user '#{params[:user_lookup]}'."
          end
        else
          @search_error = "No user found for '#{params[:user_lookup]}'."
        end
      end
    end

    # when deleting the only item on a page, redirect to the previous page to avoid issues
    if @pagy && @users.empty? && @pagy.count.positive? && @pagy.page > 1
      redirect_to users_path(list_params.merge(page: @pagy.last)) and return
    end
  end

  # GET /users/:id. Loads the user detail modal with their staff or
  # academic access info depending on user_type.
  def show
    authorize! :read, @user
  end

  # GET /users/:id/edit. Renders the edit user modal. For academic
  # users it also lists their CCA memberships with quick links to the
  # manage CCA members page.
  def edit
    authorize! :edit, User
  end

  # PATCH /users/:id. Saves changes to user_type. When user_type
  # actually changes, the controller also revokes accesses that no
  # longer apply (e.g. removing staff accesses when changing to
  # academic).
  def update
    authorize! :edit, User
    
    if @user.update(user_type_params)

      # remove staff accesses if new user type is academic / none
      if @user.user_type != UserType::STAFF
        User.transaction do
          StaffAccess.active.where(user_id: @user.id).find_each(&:destroy!)
        end
      end

      # remove academic accesses if new user type is staff / none
      if @user.user_type != UserType::ACADEMIC
        User.transaction do
          AcademicAccess.active.where(user_id: @user.id).find_each(&:destroy!)
        end
      end

      redirect_to users_path(list_params), 
                  notice: I18n.t('users.update.success'),
                  status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def create
    user = User.new(user_params)
    # user = User.new(username: params[:user][:username])
    user.get_info_from_ldap
    user.save
  end

  # POST /users/manual_create. Looks up a MUSE username via LDAP and
  # creates a User row if the lookup succeeds. Falls back with an
  # alert if the username is not found.
  def manual_create
    authorize! :create, User

    user_type = params.require(:user).permit(:user_type)[:user_type]

    user = User.create_new_user_from_ldap(params[:user_lookup], user_type)
    if user&.save
      redirect_to users_path(tab: 'create'),
                  notice: I18n.t('users.create.success'),
                  status: :see_other
    else
      redirect_to users_path(tab: 'create', user_lookup: params[:user_lookup]),
                  alert: I18n.t('users.create.failed')
    end
  end

  # DELETE /users/:id. Revokes the user's academic accesses, staff
  # accesses, and training assignments, then sets discarded_at on the
  # user. All inside one transaction.
  def destroy
    authorize! :destroy, @user

    User.transaction do
      AssignedTraining.active.where(user_id: @user.id).find_each(&:destroy!)
      StaffAccess.active.where(user_id: @user.id).find_each(&:destroy!)
      AcademicAccess.active.where(user_id: @user.id).find_each(&:destroy!)
      @user.destroy!
    end

    redirect_to users_path(list_params),
                notice: I18n.t('users.delete.success'),
                status: :see_other
  end

  # PATCH /users/:id/reactivate. Clears the discarded_at flag on a
  # previously deactivated user so they can sign in again. Their
  # previous accesses are not automatically restored.
  def reactivate
    authorize! :destroy, @user

    @user.discarded_at = nil
    
    if @user.save
      redirect_to users_path(list_params), 
                  notice: I18n.t('users.reactivate.success'),
                  status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_user
    @user = User.find(params.expect(:id))
  end

  def user_type_params
    params.expect(user: %i[user_type])
  end

  def user_params
    params.expect(user: %i[first_name surname user_type])
  end

  def available_staff_accesses(user)
    already_assigned = user.staff_accesses
                           .active
                           .pluck(:role)
    RoleMee::VALUES.excluding(already_assigned)
  end

  # funky session stuff for pages with tabs that have filters within the tabs
  def persist_page_result_limit
    # delete existing session if not coming from other tab on manage users page
    if request.referer.blank? || !request.referer.include?(users_path)
      session.delete(:users_active_tab)
      session.delete(:users_per_page)
    end

    # get active tab
    session[:users_active_tab] = params[:tab] if params[:tab].present?
    @active_tab = params[:tab] || session[:users_active_tab] || 'academics'
    
    # get result limit 
    session[:users_per_page] = params[:per_page] if params[:per_page].present?
    @per_page = session[:users_per_page] || 10

    # frankenstein the url back together
    if params[:tab].blank? || params[:per_page].blank?
      redirect_to request.query_parameters.merge(tab: @active_tab, per_page: @per_page)
      return nil
    end

    # finally, get the limit
    return limit = @per_page.to_i.clamp(5, 50)
  end

  def set_searches
    @searches = [:full_name_or_username_cont]
    @search_placeholder = 'Search name or username...'
  end

  def set_filters(type)
    case type
    when 'academics'
      @filters = [
        {
          label: 'Date Created',
          type: :date_range,
          attribute: :user_created_at_date
        },
        {
          label: 'CCA Membership',
          type: :select,
          attribute: :active_academic_accesses_cca_title_in,
          leave_format: true,
          collection: Cca.active.distinct.order(:title).pluck(:title)
        }
      ]
    when 'staff'
      @filters = [
        {
          label: 'Staff Role',
          type: :select,
          attribute: :active_staff_accesses_role_in,
          leave_format: true,
          collection: RoleMee::VALUES.map { |type| [RoleMee.humanise(type), type] }
        },
        {
          label: 'Date Created',
          type: :date_range,
          attribute: :user_created_at_date
        }
      ]
    when 'unset'
      @filters = [
        {
          label: 'Date Created',
          type: :date_range,
          attribute: :user_created_at_date
        }
      ]
    when 'deactivated'
      @filters = [
        {
          label: 'User Type',
          type: :select,
          attribute: :user_type_in,
          leave_format: true,
          collection: UserType::VALUES.map { |type| [UserType.humanise(type), type] }
        },
        {
          label: 'Date Created',
          type: :date_range,
          attribute: :user_created_at_date
        },
        {
          label: 'Date Deactivated',
          type: :date_range,
          attribute: :user_discarded_at_date
        }
      ]
    end
  end

  def set_sorts
    @sorts = [
      ['Username (A-Z)', 'username asc'],
      ['Username (Z-A)', 'username desc'],
      ['Surname (A-Z)', 'surname asc'],
      ['Surname (Z-A)', 'surname desc'],
      ['First Name (A-Z)', 'first_name asc'],
      ['First Name (Z-A)', 'first_name desc'],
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
