# frozen_string_literal: true

# Public CCA team information pages.
#
# `#show` renders the CCA overview page: description, members and their
# team roles, the risk assessment link, a recent activity feed, and the
# budget summary if the user can read budgets.
#
# `#index` is the staff facing list of every CCA, with search, filters,
# and sort.
#
# `#purchases` lists the CCA's purchase requests with full filter, sort,
# and search.
#
# `#destroy` soft deletes a CCA, revokes its members, soft deletes its
# budgets, and auto withdraws any in progress purchases. Everything runs
# inside one transaction so a partial state cannot stick.
#
# `#import_ccas` accepts XLSX uploads from sysadmins and bulk creates
# CCAs along with their members, budgets, and roles.
class CcasController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!
  before_action :set_cca, only: [:show]
  before_action :authorise_cca_access, only: %i[show]

  include CcaActivityHelper

  # GET /ccas. Staff and academic leads (with CCA edit permission) see
  # the full list. Anyone else gets redirected to their own CCA's show
  # page with a flash explaining why.
  def index
    unless current_user.user_type == UserType::STAFF || (current_user.user_type == UserType::ACADEMIC && can?(:edit, Cca))
      redirect_to(
        cca_path(current_user.ccas.first),
        alert: "You are not authorised to access the CCA list. Redirected to your CCA page instead."
      )
      return
    end

    set_searches_ccas

    @q = Cca.active
            .includes(academic_accesses: :user)
            .ransack(global_search_params)

    @academic_lead_role = TeamRole.find_by(role_type: RoleTypeAcademic::ACADEMIC_LEAD)

    # sorts and pagination
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
    @q.sorts = 'title asc' if @q.sorts.empty?

    @ccas = @q.result
    @pagy, @ccas = pagy(@ccas, limit: result_limit)

    set_filters_ccas
    set_sorts_ccas
  end

  # DELETE /ccas/:id. Applies the soft delete: revokes academic
  # accesses, soft deletes budgets, and auto withdraws any purchase
  # still in a withdrawable stage (skipping ones already withdrawn or
  # declined). Wrapped in a transaction so partial failure rolls back.
  def destroy
    cca = Cca.find(params[:id])
    authorize! :destroy, cca

    Cca.transaction do
      Budget.active.where(cca_id: cca.id).find_each(&:destroy!)
      AcademicAccess.active.where(cca_id: cca.id).find_each(&:destroy!)

      Purchase.where(cca_id: cca.id).find_each do |purchase|
        next unless purchase.current_stage.in?(Purchase.withdrawable_statuses) &&
                    purchase.current_step&.reviewer_action != ReviewerAction::WITHDRAW &&
                    purchase.current_step&.reviewer_action != ReviewerAction::DECLINE

        purchase.withdraw!(user: current_user, comment: 'CCA deleted.')
      end

      cca.destroy!
    end

    redirect_to ccas_path, notice: I18n.t('ccas.delete.success')
  end

  # GET /ccas/:id. For academic users, ignores the URL id and shows
  # their currently selected CCA instead, so they cannot accidentally
  # load a CCA they are not a member of.
  def show
    if current_user.user_type != UserType::STAFF && @user_cca.present?
      @cca = @user_cca
    else
      set_cca
    end
    authorise_cca_access_for_cca(@cca)

    # only show budget to authorised users
    @budgets = can?(:read, Budget) ? Budget.active.where(cca_id: @cca.id) : nil
    @show_budgets = (can?(:read, Budget) && @budgets&.any?)

    # get members for the cca, separating those with roles (e.g. academic lead) from those without (e.g. student)
    no_perms_roles = TeamRole
                       .active
                       .where(role_type: RoleTypeAcademic::STUDENT)
                       .or(
                         TeamRole
                           .active
                           .where(role_type: RoleTypeAcademic::CUSTOM)
                       )
                       .pluck(:id)

    @non_roled_members = AcademicAccess.active.where(cca_id: @cca.id)
                                     .where(team_role_id: no_perms_roles)
                                     .includes(:user, :team_role)

    @roled_members = AcademicAccess.active.where(cca_id: @cca.id)
                                   .where.not(team_role_id: no_perms_roles)
                                   .includes(:user, :team_role)

    # get recent activity for this cca, including purchase updates, budget updates, cca changes
    @recent_activity = get_recent_activity_for_cca(@cca.id, 20)

    respond_to do |format|
      format.html
      format.xlsx {
        if @cca.nil?
          redirect_to cca_path(@cca), alert: 'No CCA selected!'
        # elsif @budgets.nil?
        #   redirect_to cca_path(@cca), alert: 'No budgets selected!'
        else
          authorize! :export, Cca
          @cca_members = @cca.users
                         .joins(academic_accesses: :team_role)
                         .merge(AcademicAccess.active)
                         .order('team_roles.id')

          # We don't call .active as for Purchase, we don't have a way to soft-
          # -delete them
          @purchases = Purchase.includes(:requestor, :budget, :items, :supplier)
                       .where(cca_id: @cca.id)

          response.headers[
            'Content-Disposition'
          ] = 'attachment; filename=cca.xlsx'
        end
      }
    end
  end

  # GET /ccas/purchases. Staff users see purchases across every active
  # CCA. Academic users only see purchases for their currently selected
  # CCA. Includes the heavy associations up front so the table render
  # does not N+1.
  def purchases
    # safe redirect
    if current_user.user_type == UserType::NONE || (current_user.user_type == UserType::ACADEMIC && @user_cca.blank?)
      redirect_to(
        root_path,
        alert: "You are not currently assigned to any CCAs.
                Contact a system admin if this is unexpected."
      )
      return
    end

    # decide purchase data to display to user based on user type
    is_staff = current_user.user_type == UserType::STAFF

    set_searches_purchases(is_staff)

    if is_staff
      # staff see all cca purchases
      @q = Purchase.joins(:cca)
                   .where(ccas: { discarded_at: nil })
                   .includes(:cca, :requestor, :current_step, :supplier, items: :item_categories)
                   .ransack(global_search_params)
      @page_title = 'All CCA Purchases'
      @page_text = 'Purchases and requests of any stage made by all CCAs.'
    else
      # academics only see purchase related to current cca
      @q = Purchase.where(cca: @user_cca)
                   .includes(:requestor, :current_step, :supplier, items: :item_categories)
                   .ransack(global_search_params)
      @page_title = "Your CCA's Purchases"
      @page_text = "Open and closed purchase requests for #{@user_cca&.title}."
    end

    @q.sorts = 'updated_at desc' if @q.sorts.empty?
    @purchases = @q.result
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
    @pagy, @purchases = pagy(@purchases, limit: result_limit)

    set_filters_purchases(is_staff)
    set_sorts_purchases(is_staff)

    @staff_user = is_staff
  end

  # POST /ccas/import. Takes one or more XLSX files (one per CCA),
  # delegates the per file work to CcaImportHelper, and reports success
  # and failure counts in the flash. Falls back to a generic error
  # message if any unexpected exception escapes.
  def import_ccas
    authorize! :manage, Cca

    unless helpers.uploaded_file_exists_in_params?(params)
      redirect_to manage_ccas_path(tab: 'ccas-upload'),
                  alert: I18n.t('upload.must-select-file'),
                  status: :see_other
      return
    end

    files = helpers.get_uploaded_files(params)
    if files.empty?
      redirect_to manage_ccas_path(tab: 'ccas-upload'),
                  alert: I18n.t('upload.must-select-file'),
                  status: :see_other
      return
    end

    successes = 0
    failures = 0
    files.each do |file|
      if File.exist?(file.path)
        successes += 1
        helpers.process_cca_xlsx_file(file)
      else
        failures += 1
      end
    end
    redirect_to manage_ccas_path(tab: 'ccas-upload'),
                notice: "Processed #{successes} files; #{failures} failed. Check your notifications for per-file results."

  rescue StandardError
    redirect_to manage_ccas_path(tab: 'ccas-upload'),
                alert: I18n.t('ccas.import.unexpected-error'),
                status: :see_other
  end

  private

  def set_cca
    @cca = Cca.find(params[:id])
  end

  def authorise_cca_access
    # Check if user can access this CCA
    unless can?(:read, @cca)
      redirect_to root_path, status: :forbidden
      return
    end
  end

  def authorise_cca_access_for_cca(cca)
    # Check if user can access the given CCA
    unless can?(:read, cca)
      redirect_to root_path, status: :forbidden
      return
    end
  end

  def parse_decimal(value)
    return if value.blank?

    BigDecimal(value.to_s)
    rescue ArgumentError
    nil
  end

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end

  def set_searches_ccas
    @searches = [:title_or_description_cont]
    @search_placeholder = 'Search title/description...'
  end

  def set_filters_ccas
    @filters = [
      {
        label: 'Member Count',
        type: :range,
        attribute: :total_members
      },
      {
        label: 'Date Created',
        type: :date_range,
        attribute: :cca_created_at_date
      },
      {
        label: 'Date Updated',
        type: :date_range,
        attribute: :cca_updated_at_date
      }
    ]
  end

  def set_sorts_ccas
    @sorts = [
      ['CCA Title (A-Z)', 'title asc'],
      ['CCA Title (Z-A)', 'title desc'],
      ['Member Count (Low to High)', 'total_members asc'],
      ['Member Count (High to Low)', 'total_members desc'],
      ['Recently Updated', 'updated_at desc'],
      ['Oldest Updated', 'updated_at asc'],
      ['Recently Created', 'created_at desc'],
      ['Oldest Created', 'created_at asc']
    ]
  end

  def set_searches_purchases(is_staff)
    @searches = [:brief_description_or_requestor_surname_or_supplier_supplier_name_cont]
    @search_placeholder = 'Search desc/requestor/supplier...'
  end

  def set_filters_purchases(is_staff)
    if is_staff
      @filters = [
        {
          label: 'CCA',
          type: :select,
          attribute: :cca_title_in,
          collection: Cca.active.distinct.order(:title).pluck(:title)
        },
        {
          label: 'Trusted Supplier?',
          type: :boolean,
          attribute: :supplier_trusted_eq,
          collection: [%w[Trusted true], ['Not Trusted', 'false']]
        },
        {
          label: 'Categories',
          type: :select,
          attribute: :active_items_item_categories_category_in,
          collection: Category::VALUES.map { |cat| [Category.humanise(cat), cat] }
        },
        {
          label: 'Total Cost',
          type: :range,
          attribute: :total_cost
        },
        {
          label: 'Approval Stage',
          type: :select,
          attribute: :current_step_stage_eq,
          leave_format: true,
          collection: Stage::VALUES.map { |stage| [Stage.humanise(stage), stage] }
        },
        {
          label: 'Status',
          type: :select,
          attribute: :current_step_computed_status_in,
          collection: [
            ['Review Pending', 'pending_review'],
            ['Changes Required', ReviewerAction::REQUEST_MORE_INFO], 
            ['Request Declined', ReviewerAction::DECLINE], 
            ['Order Approved', 'approved_status'], 
            ['Order Placed', 'placed_status']
          ]
        },
        {
          label: 'Date Submit',
          type: :date_range,
          attribute: :created_at_date
        }
      ]
    else
      @filters = [
        {
          label: 'Trusted Supplier?',
          type: :boolean,
          attribute: :supplier_trusted_eq,
          collection: [%w[Trusted true], ['Not Trusted', 'false']]
        },
        {
          label: 'Categories',
          type: :select,
          attribute: :active_items_item_categories_category_in,
          collection: Category::VALUES.map { |cat| [Category.humanise(cat), cat] }
        },
        {
          label: 'Total Cost',
          type: :range,
          attribute: :total_cost
        },
        {
          label: 'Status',
          type: :select,
          attribute: :current_step_computed_status_in,
          collection: [
            ['Review Pending', 'pending_review'],
            ['Changes Required', ReviewerAction::REQUEST_MORE_INFO], 
            ['Request Declined', ReviewerAction::DECLINE], 
            ['Order Approved', 'approved_status'], 
            ['Order Placed', 'placed_status']
          ]
        },
        {
          label: 'Date Submit',
          type: :date_range,
          attribute: :created_at_date
        }
      ]
    end
  end

  def set_sorts_purchases(is_staff)
    if is_staff
      @sorts = [
        ['Recently Updated', 'updated_at desc'],
        ['Oldest Updated', 'updated_at asc'],
        ['Recently Submitted', 'created_at desc'],
        ['Oldest Submitted', 'created_at asc'],
        ['Purchase Desc. (A-Z)', 'brief_description asc'],
        ['Purchase Desc. (Z-A)', 'brief_description desc'],
        ['CCA Title (A-Z)', 'cca_title asc'],
        ['CCA Title (Z-A)', 'cca_title desc'],
        ['Requestor (A-Z)', 'requestor_surname asc'],
        ['Requestor (Z-A)', 'requestor_surname desc'],
        ['Total Cost (Low to High)', 'unit_cost asc'],
        ['Total Cost (High to Low)', 'unit_cost desc'],
        ['Supplier (A-Z)', 'supplier_supplier_name asc'],
        ['Supplier (Z-A)', 'supplier_supplier_name desc']
      ]
    else
      @sorts = [
        ['Recently Updated', 'updated_at desc'],
        ['Oldest Updated', 'updated_at asc'],
        ['Recently Submitted', 'created_at desc'],
        ['Oldest Submitted', 'created_at asc'],
        ['Purchase Desc. (A-Z)', 'brief_description asc'],
        ['Purchase Desc. (Z-A)', 'brief_description desc'],
        ['Requestor (A-Z)', 'requestor_surname asc'],
        ['Requestor (Z-A)', 'requestor_surname desc'],
        ['Total Cost (Low to High)', 'unit_cost asc'],
        ['Total Cost (High to Low)', 'unit_cost desc'],
        ['Supplier (A-Z)', 'supplier_supplier_name asc'],
        ['Supplier (Z-A)', 'supplier_supplier_name desc']
      ]
    end
  end
end
