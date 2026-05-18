# frozen_string_literal: true

# The heart of the workflow: every action on a purchase request runs
# through here. This is the biggest controller in the project.
#
# REQ-09/REQ-14/REQ-17/REQ-21/REQ-24/REQ-25.
#
# Standard CRUD:
# `#new` and `#create` build the purchase request form and persist
#   the submitted form, including nested items and item categories.
# `#create` also fires the first ApprovalStep via `Purchase#submit!`.
# `#show` renders the full purchase detail with timeline, items, and
#   the role-appropriate action panel.
# `#edit` and `#update` let the requestor (and only the requestor)
#   change fields and items before the request is ordered.
#
# Reviewer actions (safety, finance):
# `#approve`, `#decline`, `#request_more_info`, `#send_back`,
# `#escalate`. Each runs `Purchase#transition_to!` with a
# ReviewerAction and notifies relevant users via NotificationService
# and email mailers.
#
# Technician actions (at ORDER_APPROVED):
# `#mark_ordered` closes the request as ORDER_PLACED.
# `mark_unable_to_order` sends it back to MEE_FINANCE_REVIEW for
# alternative-supplier requests via finance.
#
# Other actions:
# `#pending` is the role-aware pending requests list (student sees
# their own, reviewers see what they can act on).
# `#withdrawn` is the student-only cancel action.
# `#takeover` lets elevated CCA members (Finance Officer/Safety
# Officer/Project Lead, finance-trained) take ownership of another
# student's request inside the same CCA.
#
# `block_if_awaiting_student_response` is a before-filter that stops
# reviewers action on a request when the student has not responded to
# the most recent "request more info" yet.
class PurchasesController < ApplicationController
  include Pagy::Method

  before_action :authenticate_user!
  # load_and_authorize_resource except: %i[pending]
  before_action :load_purchase,
                only: %i[approve decline request_more_info send_back withdraw mark_ordered mark_unable_to_order
                         takeover escalate prioritise]
  before_action :block_if_awaiting_student_response, only: %i[approve decline request_more_info send_back]

  PURCHASE_FIELDS = %i[
    brief_description
    budget
    no_of_items
    purpose
    risk_ass_covered
    tech_file_needed
    risk_ass_url
    tech_file_url
    supplier_reason
    supplier_trusted
    total_quantity
    total_cost
  ].freeze

  SUPPLIER_FIELDS = %i[
    selected
    other_supplier
    other_supplier_code
  ].freeze

  ITEM_FIELDS = [
    :id,
    :description,
    :item_cost,
    :item_url,
    :quantity,
    :unit_cost,
    :vat_included,
    { category: {} },
    { custom_categories: [] }
  ].freeze

  # GET /purchases/:id. Loads the purchase, its items (active only),
  # its approval steps, all change logs (purchase, item, item category),
  # and computes the legal transitions for the current viewer.
  def show
    id = params[:id]
    @purchase = Purchase.find_by(id: id)
    if @purchase.nil?
      not_found
      return
    end
    authorize! :read, @purchase

    @budget_data = BudgetDatum.find(@purchase.budget.budget_data_id)
    @steps = ApprovalStep.where(purchase_id: id)
    @current_step = nil
    @asked_for_changes = nil
    if @steps.length.positive?
      @current_step = @steps[-1]
      @steps = @steps[...-1]

      # for every situation except this one case, all steps should be shown
      if @steps.length > 0 && @current_step.pending? && @steps[-1].reviewer_action == ReviewerAction::REQUEST_MORE_INFO
        @asked_for_changes = true
      end

      # @steps = @steps[...-1]
    end

    @items = @purchase.items.active
    @item_logs = @purchase.item_logs
    @purchase_logs = @purchase.purchase_logs
    @timeline_data = (@item_logs + @purchase_logs + @steps).sort_by(&:updated_at)
    @stages = Stage.values

    # the legal transitions we can send back to are the ones before our current stage
    # & the total set of legal transitions
    @legal_transitions = []
    @stages.each do |stage|
      break if stage == @current_step.stage

      @legal_transitions.push stage
    end
    @legal_transitions &= Purchase::TRANSITIONS[@current_step.stage]

    @item_total_cost = @items.reduce(0) { |sum, item| sum + item.total_cost }
    @total_number_items = @items.reduce(0) { |sum, item| sum + item.quantity }

    # Check for budget overspend warnings during review stages
    @warning_message = check_and_set_budget_warnings

    respond_to do |format|
      format.html
      format.pdf do
        unless [Stage::ORDER_APPROVED, Stage::ORDER_PLACED].include?(@purchase.current_stage)
          redirect_to @purchase, alert: 'PDF export is only available for approved or ordered purchases.'
          return
        end

        pdf = PurchaseOrderPdf.new(@purchase)
        send_data pdf.render,
                  filename: "CCAManage-Purchase-#{@purchase.id}-#{Date.current}.pdf",
                  type: 'application/pdf',
                  disposition: 'attachment'
      end
    end
  end

  # GET /purchases/pending. For students, lists their own ongoing
  # requests. For reviewers, lists the queue of requests waiting at
  # their stage. Sorted oldest first with full filter, sort, and
  # search.
  def pending
    set_searches

    # students viewing their own requests
    if can?(:create, Purchase)
      set_searches_student
      @q = Purchase.joins(:current_step)
                   .where(requestor: current_user.id)
                   .open_or_recently_closed_without_withdraw
                   .ransack(global_search_params)
      @q.sorts = 'updated_at desc' if @q.sorts.empty?

    # request reviewers
    elsif can?(:approve, Purchase)
      @q = Purchase.accessible_by(current_ability, :approve)
                   .joins(:current_step)
                   .merge(ApprovalStep.pending)
                   .where.not(id: Purchase.awaiting_student_response)
                   .includes(:cca, :requestor, :supplier, :purchase_logs, :approval_steps, items: :item_logs)
                   .ransack(global_search_params)
      @q.sorts = 'updated_at asc' if @q.sorts.empty?

    # cca technicians
    elsif can?(:mark_ordered, Purchase)
      @q = Purchase.accessible_by(current_ability, :mark_ordered)
                   .joins(:current_step)
                   .merge(ApprovalStep.pending)
                   .includes(:cca, :requestor, :supplier, :purchase_logs, :approval_steps, items: :item_logs)
                   .ransack(global_search_params)
      @q.sorts = 'updated_at asc' if @q.sorts.empty?

    # deny access - unauthorised
    else
      raise CanCan::AccessDenied.new(
        'You are not authorized to access this page.', :pending, Purchase
      )
    end

    # set results on page
    @requests = @q.result
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
    @pagy, @requests = pagy(@requests, limit: result_limit)

    # set up page
    set_page_header_text(can?(:create, Purchase), can?(:approve, Purchase))
    set_filters(can?(:create, Purchase))
    set_sorts(can?(:create, Purchase))
  end

  # GET /purchases/new. Renders the purchase form with empty defaults
  # for one starter item. Pre populates budget and supplier options
  # based on the current user's CCA.
  def new
    @cca = session[:user_cca_id].present? ? Cca.where(id: session[:user_cca_id]).first : @user_cca
    unless @cca && can?(:create, Purchase)
      redirect_to(
        '/',
        alert: 'You are not currently authorised to make purchase requests.
          Contact a system admin if this is unexpected.'
      )
      return
    end

    @purchase = Purchase.new
    load_categories_budgets
    @form_state = default_form_state
  end

  # GET /purchases/:id/edit. Loads the existing purchase data into the
  # same form used by new. Only callable on purchases the user has edit
  # rights on (drafts, returned for more info, etc.).
  def edit
    @purchase = Purchase.find(params[:id])
    authorize! :update, @purchase

    if @purchase.terminal? || !Purchase.editable_statuses.include?(@purchase.current_stage)
      redirect_to @purchase, alert: 'This purchase request can no longer be edited.'
      return
    end

    load_categories_budgets(@purchase)
    @form_state = build_form_state_from_purchase(@purchase)
  end

  # POST /purchases. Validates the submitted purchase payload, creates
  # the purchase along with its items and item categories, then either
  # saves it as a draft or submits it into the approval chain.
  def create
    authorize! :create, Purchase
    @purchase = Purchase.new
    load_categories_budgets

    errors = []
    budget = fetch_budget_for_current_user(errors)
    supplier = resolve_supplier(errors)
    items_payload = parse_items_payload(errors)

    brief_description = normalise_text(purchase_field(:brief_description), max_length: 1000)
    purpose = normalise_text(purchase_field(:purpose), max_length: 1000)
    errors << 'Brief description is required.' if brief_description.blank?
    errors << 'Purpose is required.' if purpose.blank?

    risk_ass_covered = normalise_text(purchase_field(:risk_ass_covered))&.downcase
    tech_file_needed = normalise_text(purchase_field(:tech_file_needed))&.downcase

    risk_assessment_url = if risk_ass_covered == 'no'
                            parse_optional_http_url(purchase_field(:risk_ass_url),
                                                    field_name: 'Risk assessment URL',
                                                    errors: errors)
                          end

    technical_file_url = if tech_file_needed == 'yes'
                           parse_optional_http_url(purchase_field(:tech_file_url),
                                                   field_name: 'Technical file URL',
                                                   errors: errors)
                         end

    if risk_ass_covered == 'no' && risk_assessment_url.blank?
      errors << 'Risk assessment URL is required for items not covered by CCA risk assessment.'
    end

    if tech_file_needed == 'yes' && technical_file_url.blank?
      errors << 'You\'ve indicated a technical file is necessary for items in this request, please provide the file\'s URL in the correct field.'
    end

    untrusted_supplier_reason = nil
    if supplier&.trusted == false
      untrusted_supplier_reason = normalise_text(purchase_field(:supplier_reason), max_length: 500)
      errors << 'Reason for using a non-trusted supplier is required.' if untrusted_supplier_reason.blank?
    end

    if errors.any?
      @form_state = build_form_state_from_params(params)
      @form_errors = errors
      return render :new, status: :unprocessable_content
    end

    Purchase.transaction do
      supplier.save! if supplier.new_record?

      @purchase.assign_attributes(
        requestor: current_user,
        cca: budget.cca,
        budget: budget,
        supplier: supplier,
        purpose: purpose,
        brief_description: brief_description,
        risk_assessment_url: risk_assessment_url,
        technical_file_url: technical_file_url,
        untrusted_supplier_reason: untrusted_supplier_reason
      )
      @purchase.submit!(user: current_user)

      safety_reviewers = User.joins(:staff_accesses)
                             .where(staff_accesses: { role: [RoleMee::SAFETY_TEAM, RoleMee::SAFETY_COORDINATOR],
                                                      revoked_at: nil })
                             .distinct
      NotificationService.send_to(
        notifiable: @purchase,
        users: safety_reviewers,
        title: 'New Purchase Request',
        message: 'A new purchase request has been submitted and requires your review.',
        priority: Priority::URGENT
      )
      NotificationService.send_to(
        notifiable: @purchase,
        users: @purchase.requestor,
        title: 'Purchase Request Submitted',
        message: 'Your purchase request has been submitted and is awaiting safety review.',
        priority: Priority::NOT_URGENT
      )

      items_payload.each do |item_payload|
        item = @purchase.items.create!(
          description: item_payload[:description],
          product_code: item_payload[:product_code],
          product_url: item_payload[:product_url],
          quantity: item_payload[:quantity],
          unit_cost: item_payload[:unit_cost],
          vat_included: item_payload[:vat_included],
          is_original_purchase: true
        )

        item_payload[:categories].each do |category|
          item.item_categories.create!(
            category: category,
            kind: 'predefined',
            log_creator_id: current_user.id,
            is_original_purchase: true,
          )
        end

        item_payload[:custom_categories].each do |custom|
          item.item_categories.create!(
            category: custom,
            kind: 'custom',
            log_creator_id: current_user.id,
            is_original_purchase: true,
          )
        end
      end
    end

    redirect_to(root_path, notice: 'Purchase request submitted successfully.')
  rescue ActiveRecord::RecordInvalid => e
    @form_state = build_form_state_from_params(params)
    @form_errors = e.record.errors.full_messages
    render :new, status: :unprocessable_content
  end

  # PATCH /purchases/:id. Persists changes to a purchase. Tracks each
  # field change via the LogChanges concern with the current user as
  # the editor.
  def update
    @purchase = Purchase.find(params[:id])
    authorize! :update, @purchase

    if @purchase.terminal? || !Purchase.editable_statuses.include?(@purchase.current_stage)
      redirect_to @purchase, alert: 'This purchase request can no longer be edited.'
      return
    end

    load_categories_budgets(@purchase)

    errors = []
    budget = fetch_budget_for_current_user(errors)
    supplier = resolve_supplier(errors)
    items_payload = parse_items_payload(errors)

    brief_description = normalise_text(purchase_field(:brief_description), max_length: 1000)
    purpose = normalise_text(purchase_field(:purpose), max_length: 1000)
    errors << 'Brief description is required.' if brief_description.blank?
    errors << 'Purpose is required.' if purpose.blank?

    risk_ass_covered = normalise_text(purchase_field(:risk_ass_covered))&.downcase
    tech_file_needed = normalise_text(purchase_field(:tech_file_needed))&.downcase

    risk_assessment_url = if risk_ass_covered == 'no'
                            parse_optional_http_url(purchase_field(:risk_ass_url),
                                                    field_name: 'Risk assessment URL',
                                                    errors: errors)
                          end

    technical_file_url = if tech_file_needed == 'yes'
                           parse_optional_http_url(purchase_field(:tech_file_url),
                                                   field_name: 'Technical file URL',
                                                   errors: errors)
                         end

    if risk_ass_covered == 'no' && risk_assessment_url.blank?
      errors << 'Risk assessment URL is required for items not covered by CCA risk assessment.'
    end

    if tech_file_needed == 'yes' && technical_file_url.blank?
      errors << 'You\'ve indicated a technical file is necessary for items in this request, please provide the file\'s URL in the correct field.'
    end

    untrusted_supplier_reason = nil
    if supplier&.trusted == false
      untrusted_supplier_reason = normalise_text(purchase_field(:supplier_reason), max_length: 500)
      errors << 'Reason for using a non-trusted supplier is required.' if untrusted_supplier_reason.blank?
    end

    if errors.any?
      @form_state = build_form_state_from_params(params)
      @form_errors = errors
      return render :edit, status: :unprocessable_content
    end

    Purchase.transaction do
      supplier.save! if supplier.new_record?

      @purchase.log_creator_id = current_user.id
      @purchase.update!(
        budget: budget,
        supplier: supplier,
        purpose: purpose,
        brief_description: brief_description,
        risk_assessment_url: risk_assessment_url,
        technical_file_url: technical_file_url,
        untrusted_supplier_reason: untrusted_supplier_reason
      )

      # Match submitted items to existing rows by database id. Update in
      # place, create new rows for items added on this submit, and soft-delete
      # rows that no longer appear. LogChanges fires only on real attribute
      # changes (it inspects saved_changes), so unchanged items produce no
      # log noise; only fields that actually move write a log row.
      existing_items = @purchase.items.active.index_by(&:id)
      submitted_ids = []

      items_payload.each do |item_payload|
        if item_payload[:id] && (item = existing_items[item_payload[:id]])
          submitted_ids << item.id
          item.log_creator_id = current_user.id
          item.update!(
            description: item_payload[:description],
            product_code: item_payload[:product_code],
            product_url: item_payload[:product_url],
            quantity: item_payload[:quantity],
            unit_cost: item_payload[:unit_cost],
            vat_included: item_payload[:vat_included],
          )

        # Predefined and custom categories both live in item_categories
        # now. The (item_id, category) primary key means a category
        # string is unique per item regardless of kind, so we can still
        # diff on the string and just set the right kind when adding.
        desired = item_payload[:categories].map { |c| [c, 'predefined'] } +
                  item_payload[:custom_categories].map { |c| [c, 'custom'] }
        desired_strings = desired.map(&:first)
        current_strings = item.item_categories.active.map(&:category)

        (current_strings - desired_strings).each do |cat|
            ic = item.item_categories.active.find_by(category: cat)
            next unless ic

            ic.log_creator_id = current_user.id
            ic.destroy
          end

        desired.each do |category, kind|
          next if current_strings.include?(category)

          item.item_categories.create!(
            category: category,
            kind: kind,
            log_creator_id: current_user.id
          )
          end
        else
          item = @purchase.items.create!(
            description: item_payload[:description],
            product_code: item_payload[:product_code],
            product_url: item_payload[:product_url],
            quantity: item_payload[:quantity],
            unit_cost: item_payload[:unit_cost],
            vat_included: item_payload[:vat_included],
            log_creator_id: current_user.id
          )

          item_payload[:categories].each do |category|
          item.item_categories.create!(category: category, kind: 'predefined', log_creator_id: current_user.id, is_original_purchase: true)
        end

        item_payload[:custom_categories].each do |custom|
          item.item_categories.create!(category: custom, kind: 'custom', log_creator_id: current_user.id, is_original_purchase: true)
          end
        end
      end

      (existing_items.keys - submitted_ids).each do |removed_id|
        item = existing_items[removed_id]
        item.log_creator_id = current_user.id
        item.destroy
      end
    end

    redirect_to @purchase, notice: 'Purchase request updated successfully.'
  rescue ActiveRecord::RecordInvalid => e
    @form_state = build_form_state_from_params(params)
    @form_errors = e.record.errors.full_messages
    render :edit, status: :unprocessable_content
  end

  # ---------------------------------------------------------------
  # Approval workflow actions
  # ---------------------------------------------------------------

  # PATCH /purchases/:id/approve. Advances the purchase to the next
  # stage in the approval chain. Records the reviewer and optional
  # comment on the completed approval step.
  def approve
    authorize! :approve, @purchase

    next_stage = determine_next_stage_for_approve(@purchase)
    @purchase.transition_to!(
      next_stage: next_stage,
      reviewer: current_user,
      action: ReviewerAction::APPROVE,
      comment: params[:comment].presence
    )

    # Notify finance team if safety approval would cause budget overspend
    notify_finance_of_budget_overspend(next_stage)

    case next_stage
    when Stage::MEE_FINANCE_REVIEW
      finance_reviewers = User.joins(:staff_accesses)
                              .where(staff_accesses: { role: [RoleMee::FINANCE_TEAM, RoleMee::FINANCE_COORDINATOR],
                                                       revoked_at: nil })
                              .distinct
      NotificationService.send_to(
        notifiable: @purchase,
        users: finance_reviewers,
        title: 'Purchase Request Awaiting Finance Review',
        message: 'A purchase request has passed safety review and requires your review.',
        priority: Priority::URGENT
      )
      NotificationService.send_to(
        notifiable: @purchase,
        users: @purchase.requestor,
        title: 'Purchase Request Update',
        message: 'Your purchase request has passed safety review and is now awaiting finance review.',
        priority: Priority::NOT_URGENT
      )
    when Stage::ORDER_APPROVED
      technicians = User.joins(:staff_accesses)
                        .where(staff_accesses: { role: RoleMee::CCA_TECHNICIAN, revoked_at: nil })
      NotificationService.send_to(
        notifiable: @purchase,
        users: technicians,
        title: 'Purchase Request Approved',
        message: 'A purchase request has been approved and is ready to be ordered.',
        priority: Priority::URGENT
      )
      NotificationService.send_to(
        notifiable: @purchase,
        users: @purchase.requestor,
        title: 'Purchase Request Approved',
        message: 'Your purchase request has been approved and will be ordered shortly.',
        priority: Priority::NOT_URGENT
      )
    end

    redirect_to @purchase, notice: 'Purchase request approved.'
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not approve: #{e.message}"
  end

  # PATCH /purchases/:id/decline. Terminally closes the purchase with
  # a required comment explaining why.
  def decline
    authorize! :decline, @purchase

    comment = params[:comment].to_s.strip
    if comment.blank?
      redirect_to @purchase, alert: 'A comment is required when declining a request.'
      return
    end

    @purchase.transition_to!(
      next_stage: nil,
      reviewer: current_user,
      action: ReviewerAction::DECLINE,
      comment: comment
    )
    NotificationService.send_to(
      notifiable: @purchase,
      users: @purchase.requestor,
      title: 'Purchase Request Declined',
      message: 'Your purchase request has been declined. Please review the comments for more information.',
      priority: Priority::NOT_URGENT
    )

    redirect_to @purchase, notice: 'Purchase request declined.'
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not decline: #{e.message}"
  end

  # PATCH /purchases/:id/request_more_info. Sends the purchase back to
  # the requestor with a required comment. The purchase stays at the
  # current stage and re-enters review when the student responds.
  def request_more_info
    authorize! :request_more_info, @purchase

    comment = params[:comment].to_s.strip
    if comment.blank?
      redirect_to @purchase, alert: 'A comment is required when requesting more information.'
      return
    end

    @purchase.transition_to!(
      next_stage: nil,
      reviewer: current_user,
      action: ReviewerAction::REQUEST_MORE_INFO,
      comment: comment
    )

    NotificationService.send_to(
      notifiable: @purchase,
      users: @purchase.requestor,
      title: 'More Information Required',
      message: 'A reviewer has requested more information on your purchase request. Please review their comments and update your request.',
      priority: Priority::NOT_URGENT
    )

    redirect_to @purchase, notice: 'More information requested from the student.'
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not request more info: #{e.message}"
  end

  # PATCH /purchases/:id/send_back. Routes the purchase
  # back to an earlier stage chosen via the form, with a required
  # comment. Used when the scope of the request changes enough that an
  # earlier review is needed.
  def send_back
    authorize! :send_back, @purchase

    comment = params[:comment].to_s.strip
    target_stage = params[:dropdown_selection].to_s.strip

    if comment.blank?
      redirect_to @purchase, alert: 'A comment is required when sending a request back.'
      return
    end

    unless Stage.valid?(target_stage)
      redirect_to @purchase, alert: 'A valid target stage must be selected.'
      return
    end

    @purchase.transition_to!(
      next_stage: target_stage,
      reviewer: current_user,
      action: ReviewerAction::SEND_TO_PREVIOUS_STAGE,
      comment: comment
    )

    notify_stage_reviewers(target_stage)

    redirect_to @purchase, notice: "Request sent back to #{Stage.humanise(target_stage)}."
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not send back: #{e.message}"
  end

  # PATCH /purchases/:id/withdraw. Soft closes the purchase with a
  # brief reason. Approvers are not notified. Cannot be
  # undone.
  def withdraw
    authorize! :withdraw, @purchase

    comment = params[:comment].to_s.strip
    if comment.blank?
      redirect_to @purchase, alert: 'A brief reason is required when withdrawing a request.'
      return
    end

    @purchase.withdraw!(user: current_user, comment: comment)

    redirect_to root_path, notice: 'Purchase request withdrawn.'
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not withdraw: #{e.message}"
  end

  # REQ-15A: Project Lead sets or raises a request's priority weighting.
  # Setting log_creator_id before update! makes LogChanges write the
  # change to the audit trail automatically.
  def prioritise
    authorize! :prioritise, @purchase

    weighting = params[:priority_weighting].to_i
    unless weighting.between?(Purchase::MIN_PRIORITY_WEIGHTING, Purchase::MAX_PRIORITY_WEIGHTING)
      redirect_to @purchase,
                  alert: "Priority weighting must be a whole number between #{Purchase::MIN_PRIORITY_WEIGHTING} and #{Purchase::MAX_PRIORITY_WEIGHTING}."
      return
    end

    @purchase.log_creator_id = current_user.id
    @purchase.update!(priority_weighting: weighting)

    redirect_to @purchase, notice: 'Priority weighting updated.'
  rescue ActiveRecord::RecordInvalid => e
    redirect_to @purchase, alert: "Could not update priority: #{e.record.errors.full_messages.to_sentence}"
  end

  # PATCH /purchases/:id/mark_ordered. CCA technician action.
  # Terminally closes the purchase as ordered, notifies the requestor,
  # and reflects the spend in budget figures.
  def mark_ordered
    authorize! :mark_ordered, @purchase

    @purchase.mark_ordered!(user: current_user)

    NotificationService.send_to(
      notifiable: @purchase,
      users: @purchase.requestor,
      title: 'Purchase Request Ordered',
      message: 'Your purchase request has been ordered.',
      priority: Priority::NOT_URGENT
    )

    redirect_to @purchase, notice: 'Purchase marked as ordered.'
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not mark as ordered: #{e.message}"
  end

  # PATCH /purchases/:id/mark_unable_to_order. CCA technician action
  # when stock is unavailable. Routes the purchase back to
  # MEE_FINANCE_REVIEW with a comment so the student can provide an
  # alternative supplier.
  def mark_unable_to_order
    authorize! :mark_unable_to_order, @purchase

    comment = params[:comment].to_s.strip
    if comment.blank?
      redirect_to @purchase, alert: 'A reason is required when marking a purchase as unable to order.'
      return
    end

    @purchase.mark_unable_to_order!(user: current_user, comment: comment)

    finance_reviewers = User.joins(:staff_accesses)
                            .where(staff_accesses: { role: [RoleMee::FINANCE_TEAM, RoleMee::FINANCE_COORDINATOR],
                                                     revoked_at: nil })
                            .distinct
    NotificationService.send_to(
      notifiable: @purchase,
      users: finance_reviewers,
      title: 'Purchase Unable to be Ordered',
      message: 'A purchase could not be ordered. Please review and request an alternative supplier from the student.',
      priority: Priority::URGENT
    )
    NotificationService.send_to(
      notifiable: @purchase,
      users: @purchase.requestor,
      title: 'Purchase Unable to be Ordered',
      message: 'Your purchase could not be ordered. Finance review will follow up about an alternative supplier.',
      priority: Priority::NOT_URGENT
    )

    redirect_to @purchase,
                notice: 'Purchase marked as unable to order. Finance will follow up with the student about an alternative supplier.'
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not mark as unable to order: #{e.message}"
  end

  # Reviewer escalates a stalled request to the CCA's Academic Leads.
  # Reason required. Recipients = Academic Leads + requestor + previous
  # requestor (if any), excluding the escalator. Email is queued via
  # delayed_job so the controller returns immediately.
  def escalate
    authorize! :escalate, @purchase

    comment = params[:comment].to_s.strip
    if comment.blank?
      redirect_to @purchase, alert: 'A reason is required when escalating a request.'
      return
    end

    if @purchase.escalated?
      redirect_to @purchase, alert: 'This request has already been escalated.'
      return
    end

    if @purchase.cca.academic_leads.empty?
      redirect_to @purchase,
                  alert: 'Cannot escalate: this CCA has no Academic Lead assigned. Please contact a system administrator.'
      return
    end

    recipients = @purchase.escalation_recipients(excluding: current_user)

    @purchase.escalate!(escalator: current_user, comment: comment)

    NotificationService.send_to(
      notifiable: @purchase,
      users: recipients,
      title: "Purchase escalated: #{@purchase.brief_description}",
      message: "#{current_user.full_name} escalated this purchase request. Reason: #{comment}",
      priority: Priority::HIGH
    )

    EscalationMailer.notify_academic_leads(@purchase, recipients).deliver_later

    redirect_to @purchase,
                notice: "Request escalated. #{recipients.size} #{'recipient'.pluralize(recipients.size)} will be notified by email."
  rescue ActiveRecord::RecordInvalid, RuntimeError => e
    redirect_to @purchase, alert: "Could not escalate: #{e.message}"
  end

  # Elevated student (Finance Officer / Safety Officer / Project Lead with
  # finance training) takes over another student's request (REQ-22).
  # Reason required. Original requestor is notified and loses edit/withdraw
  # access; the new requestor inherits the request and its responsibilities.
  def takeover
    authorize! :takeover, @purchase

    comment = params[:comment].to_s.strip
    if comment.blank?
      redirect_to @purchase, alert: 'A reason is required when taking over a request.'
      return
    end

    Purchase.transaction do
      displaced_requestor_id = @purchase.takeover!(
        new_requestor: current_user,
        comment: comment
      )
      displaced_user = User.find(displaced_requestor_id)
      notify_displaced_requestor(displaced_requestor_id, comment)
      TakeoverMailer.takeover_notice(@purchase, current_user, displaced_user, comment).deliver_later
    end

    redirect_to @purchase, notice: 'Purchase request taken over. The original requestor has been notified.'
  rescue ActiveRecord::RecordInvalid => e
    redirect_to @purchase, alert: "Could not take over: #{e.record.errors.full_messages.to_sentence}"
  rescue RuntimeError => e
    redirect_to @purchase, alert: "Could not take over: #{e.message}"
  end

  private

  # Determines the next stage when a reviewer approves.
  # Safety review -> Finance review.
  # Finance review -> Order approved.
  def determine_next_stage_for_approve(purchase)
    case purchase.current_stage
    when Stage::MEE_SAFETY_REVIEW
      Stage::MEE_FINANCE_REVIEW
    when Stage::MEE_FINANCE_REVIEW
      Stage::ORDER_APPROVED
    else
      raise "Cannot approve from stage: #{purchase.current_stage}"
    end
  end

  def load_categories_budgets(purchase = nil)
    @categories = Category.all.map do |value|
      {
        value: value,
        text: Category.humanise(value)
      }
    end

    @budgets = if @user_cca
                 @user_cca.budgets.active.with_current_value.map do |budget|
                   {
                     id: budget.id,
                     cost_code: budget.cost_code,
                     budget_type: BudgetType.humanise(budget.budget_type),
                     purpose: budget.purpose,
                     current_value: budget.current_value,
                     remaining_budget: purchase ? budget.remaining_budget + purchase.total_cost : budget.remaining_budget
                   }
                 end
               else
                 []
               end
  end

  def fetch_budget_for_current_user(errors)
    budget_id = integer_param(purchase_field(:budget))
    if budget_id.nil?
      errors << 'A valid budget must be selected.'
      return nil
    end

    budget = Budget.active.find_by(id: budget_id)
    if budget.nil?
      errors << 'Selected budget could not be found.'
      return nil
    end

    unless current_user.ccas.exists?(id: budget.cca_id)
      errors << 'Selected budget is not available for your account.'
      return nil
    end

    budget
  end

  def resolve_supplier(errors)
    supplier_input = normalise_text(selected_supplier_value, max_length: 255)
    if supplier_input.blank?
      errors << 'Supplier is required.'
      return nil
    end

    return build_other_supplier(errors) if supplier_input.casecmp('other').zero?

    supplier_code = extract_supplier_code(supplier_input)
    supplier = Supplier.active.find_by('LOWER(supplier_code) = ?', supplier_code.downcase)
    supplier ||= Supplier.active.find_by('LOWER(supplier_name) = ?', supplier_input.downcase)

    if supplier.nil?
      errors << 'Selected supplier is not recognised. Please choose a listed supplier or select Other.'
      return nil
    end

    supplier
  end

  def build_other_supplier(errors)
    supplier_name = normalise_text(supplier_field(:other_supplier), max_length: 255)
    supplier_code = normalise_text(supplier_field(:other_supplier_code), max_length: 100)

    errors << 'Other supplier name is required.' if supplier_name.blank?
    errors << 'Other supplier code is required.' if supplier_code.blank?
    return nil if errors.any?

    existing_supplier = Supplier.active.find_by('LOWER(supplier_code) = ?', supplier_code.downcase)
    return existing_supplier if existing_supplier

    Supplier.new(
      supplier_name: supplier_name,
      supplier_code: supplier_code,
      trusted: false
    )
  end

  def parse_items_payload(errors)
    item_indices = item_indices_from_params(params)
    permitted_nested_items = permit_nested_items(params, item_indices)

    if item_indices.empty?
      errors << 'At least one item is required.'
      return []
    end

    items = []

    item_indices.each do |index|
      item_errors = []
      item_params = item_params_for_index(permitted_nested_items, index)

      description = normalise_text(item_params[:description], max_length: 1000)
      product_code = normalise_text(item_params[:item_cost], max_length: 255)
      product_url = parse_http_url(item_params[:item_url])
      quantity = decimal_param(item_params[:quantity])
      unit_cost = decimal_param(item_params[:unit_cost])
      vat_included = yes_no_param(item_params[:vat_included])
      categories = normalise_categories(item_params[:category])
      custom_categories = normalise_custom_categories(item_params[:custom_categories], predefined: categories)

      item_errors << "Item #{index}: description is required." if description.blank?
      item_errors << "Item #{index}: product code is required." if product_code.blank?
      item_errors << "Item #{index}: product URL must be a valid http(s) URL." if product_url.nil?
      item_errors << "Item #{index}: quantity must be a valid positive number." if quantity.nil? || quantity <= 0
      if unit_cost.nil? || unit_cost.negative?
        item_errors << "Item #{index}: unit cost must be a valid non-negative number."
      end
      item_errors << "Item #{index}: VAT included must be yes or no." if vat_included.nil?
      if categories.empty? && custom_categories.empty?
        item_errors << "Item #{index}: at least one category must be selected, or a custom category provided."
      end

      if item_errors.any?
        errors.concat(item_errors)
        next
      end

      items << {
        id: item_params[:id].presence&.to_i,
        description: description,
        product_code: product_code,
        product_url: product_url,
        quantity: quantity,
        unit_cost: unit_cost,
        vat_included: vat_included,
        categories: categories,
        custom_categories: custom_categories
      }
    end

    submitted_total_quantity = decimal_param(purchase_field(:total_quantity) || purchase_field(:no_of_items))
    if items.any? && !submitted_total_quantity.nil? && items.sum { |item| item[:quantity] } != submitted_total_quantity
      errors << 'Total quantity must equal the sum of item quantities.'
    end

    submitted_total_cost = decimal_param(purchase_field(:total_cost))
    if items.any? && !submitted_total_cost.nil? &&
      items.sum { |item| item[:quantity] * item[:unit_cost] } != submitted_total_cost
      errors << 'Total cost must equal the sum of item costs.'
    end

    items
  end

  def normalise_categories(raw_value)
    raw_categories = if raw_value.is_a?(ActionController::Parameters)
                       raw_value.to_h
                     elsif raw_value.is_a?(Hash)
                       raw_value
                     else
                       Array(raw_value)
                     end

    values = if raw_categories.is_a?(Hash)
               raw_categories.filter_map do |category, selected|
                 next unless category_selected?(selected)

                 normalise_text(category, max_length: 50)
               end
             else
               raw_categories.map { |value| normalise_text(value, max_length: 50) }
             end

    values
      .compact
      .select { |category| Category.valid?(category) }
      .uniq
  end

  # Cleans the free-text custom categories from the tag input: strips
  # whitespace, drops blanks, caps each at 50 chars, removes duplicates,
  # and drops any value that exactly matches a selected predefined
  # category.
  #
  # That last step is a storage requirement, not the "reject if it
  # matches a predefined value" validation. 
  # The item_categories primary key is (item_id, category), so a custom row
  # whose text is identical to an already selected predefined value
  # would collide. Predefined values are lowercase enum strings, so a
  # student typing "Electrical" still keeps it as a separate custom tag;
  # only an exact string match is dropped.
  def normalise_custom_categories(raw_value, predefined: [])
    Array(raw_value)
      .map { |value| normalise_text(value, max_length: 50) }
      .compact
      .reject(&:blank?)
      .uniq
      .reject { |value| predefined.include?(value) }
  end

  def category_selected?(value)
    case normalise_text(value)&.downcase
    when nil, '', '0', 'false', 'off', 'no'
      false
    else
      true
    end
  end

  def parse_optional_http_url(raw_value, field_name:, errors:)
    value = normalise_text(raw_value, max_length: 2000)
    return nil if value.blank?

    parsed = parse_http_url(value)
    if parsed.nil?
      errors << "#{field_name} must be a valid http(s) URL."
      return nil
    end

    parsed
  end

  def parse_http_url(raw_value)
    value = normalise_text(raw_value, max_length: 2000)
    return nil if value.blank?

    uri = URI.parse(value)
    return nil unless uri.is_a?(URI::HTTP) && uri.host.present?

    value
  rescue URI::InvalidURIError
    nil
  end

  def normalise_text(value, max_length: nil)
    normalised = value.to_s.strip.squish
    normalised = normalised.first(max_length) if max_length
    normalised.presence
  end

  def yes_no_param(value)
    case normalise_text(value)&.downcase
    when 'yes', 'true', '1'
      true
    when 'no', 'false', '0'
      false
    end
  end

  def decimal_param(value)
    stripped_value = normalise_text(value)
    return nil if stripped_value.nil?

    BigDecimal(stripped_value)
  rescue ArgumentError
    nil
  end

  def integer_param(value)
    stripped_value = normalise_text(value)
    return nil unless stripped_value&.match?(/\A\d+\z/)

    stripped_value.to_i
  end

  def extract_supplier_code(value)
    normalise_text(value.to_s.split.first, max_length: 100).to_s
  end

  def derive_supplier_trusted(typed_value)
    return nil if typed_value.blank?
    return nil if typed_value.to_s.casecmp('other').zero?

    code = extract_supplier_code(typed_value)
    return nil if code.blank?

    Supplier.active.find_by('LOWER(supplier_code) = ?', code.downcase)&.trusted
  end

  def default_form_state
    {
      brief_description: nil,
      budget: nil,
      no_of_items: nil,
      risk_ass_covered: 'yes',
      tech_file_needed: 'no',
      risk_ass_url: nil,
      tech_file_url: nil,
      purpose: nil,
      supplier: nil,
      supplier_trusted: nil,
      other_supplier: nil,
      other_supplier_code: nil,
      supplier_reason: nil,
      items: [
        {
          index: 1,
          description: nil,
          categories: [],
          custom_categories: [],
          item_cost: nil,
          item_url: nil,
          quantity: nil,
          unit_cost: nil,
          vat_included: nil
        }
      ]
    }
  end

  def build_form_state_from_params(raw_params)
    source_params = ensure_params(raw_params)
    permitted_purchase = permitted_purchase_from(source_params)
    permitted_supplier = permitted_supplier_from(source_params)
    item_indices = item_indices_from_params(source_params)
    permitted_nested_items = permit_nested_items(source_params, item_indices)

    state = {
      brief_description: normalise_text(permitted_purchase[:brief_description]),
      budget: normalise_text(permitted_purchase[:budget]),
      no_of_items: normalise_text(permitted_purchase[:no_of_items]),
      risk_ass_covered: normalise_text(permitted_purchase[:risk_ass_covered])&.downcase || 'yes',
      tech_file_needed: normalise_text(permitted_purchase[:tech_file_needed])&.downcase || 'no',
      risk_ass_url: normalise_text(permitted_purchase[:risk_ass_url], max_length: 2000),
      tech_file_url: normalise_text(permitted_purchase[:tech_file_url], max_length: 2000),
      purpose: normalise_text(permitted_purchase[:purpose], max_length: 1000),
      supplier: normalise_text(selected_supplier_value(source_params), max_length: 255),
      supplier_trusted: derive_supplier_trusted(selected_supplier_value(source_params)),
      other_supplier: normalise_text(permitted_supplier[:other_supplier], max_length: 255),
      other_supplier_code: normalise_text(permitted_supplier[:other_supplier_code], max_length: 100),
      supplier_reason: normalise_text(permitted_purchase[:supplier_reason], max_length: 500),
      items: []
    }

    state[:items] = item_indices.map do |index|
      item_params = item_params_for_index(permitted_nested_items, index)
      {
        id: item_params[:id].presence,
        index: index.to_i,
        description: normalise_text(item_params[:description], max_length: 1000),
        categories: normalise_categories(item_params[:category]),
        custom_categories: normalise_custom_categories(item_params[:custom_categories], predefined: normalise_categories(item_params[:category])),
        item_cost: normalise_text(item_params[:item_cost], max_length: 255),
        item_url: normalise_text(item_params[:item_url], max_length: 2000),
        quantity: normalise_text(item_params[:quantity], max_length: 50),
        unit_cost: normalise_text(item_params[:unit_cost], max_length: 50),
        vat_included: normalise_text(item_params[:vat_included])&.downcase
      }
    end

    state[:items] = default_form_state[:items] if state[:items].empty?
    state
  end

  def build_form_state_from_purchase(purchase)
    supplier_value = if purchase.supplier
                       "#{purchase.supplier.supplier_code} #{purchase.supplier.trusted ? '(Trusted)' : '(Not trusted)'}"
                     end

    {
      brief_description: purchase.brief_description,
      budget: purchase.budget_id.to_s,
      no_of_items: purchase.items.active.sum(:quantity).to_s,
      risk_ass_covered: purchase.risk_assessment_url.present? ? 'no' : 'yes',
      tech_file_needed: purchase.technical_file_url.present? ? 'yes' : 'no',
      risk_ass_url: purchase.risk_assessment_url,
      tech_file_url: purchase.technical_file_url,
      purpose: purchase.purpose,
      supplier: supplier_value,
      supplier_trusted: purchase.supplier&.trusted,
      other_supplier: nil,
      other_supplier_code: nil,
      supplier_reason: purchase.untrusted_supplier_reason,
      items: purchase.items.active.each_with_index.map do |item, i|
        {
          id: item.id,
          index: i + 1,
          description: item.description,
          categories: item.item_categories.active.predefined.map(&:category),
          custom_categories: item.item_categories.active.custom.map(&:category),
          item_cost: item.product_code,
          item_url: item.product_url,
          quantity: item.quantity.to_s,
          unit_cost: item.unit_cost.to_s,
          vat_included: item.vat_included ? 'yes' : 'no'
        }
      end
    }
  end

  def item_indices_from_params(source_params)
    source_params.keys.filter_map do |key|
      key.match(/\Aitem_(\d+)\z/)&.captures&.first
    end.uniq.sort_by(&:to_i)
  end

  def permit_nested_items(source_params, item_indices)
    item_indices.each_with_object({}) do |index, result|
      item_key = "item_#{index}"
      nested_item = source_params[item_key]
      next unless nested_item.is_a?(ActionController::Parameters)

      result[item_key] = nested_item.permit(*ITEM_FIELDS)
    end
  end

  def item_params_for_index(permitted_nested_items, index)
    nested_key = "item_#{index}"
    nested_item = permitted_nested_items[nested_key]
    return {} unless nested_item.present?

    nested_item.to_h.symbolize_keys
  end

  def purchase_field(key)
    permitted_purchase_from(params)[key]
  end

  def supplier_field(key)
    permitted_supplier_from(params)[key]
  end

  def selected_supplier_value(source_params = params)
    supplier_params = permitted_supplier_from(source_params)
    return supplier_params[:selected] if supplier_params[:selected].present?

    supplier_value = source_params[:supplier]
    return supplier_value unless supplier_value.is_a?(ActionController::Parameters)

    nil
  end

  def permitted_purchase_from(source_params)
    purchase_params = source_params[:purchase]
    return ActionController::Parameters.new unless purchase_params.is_a?(ActionController::Parameters)

    purchase_params.permit(*PURCHASE_FIELDS)
  end

  def permitted_supplier_from(source_params)
    supplier_params = source_params[:supplier]
    return ActionController::Parameters.new unless supplier_params.is_a?(ActionController::Parameters)

    supplier_params.permit(*SUPPLIER_FIELDS)
  end

  def ensure_params(raw_params)
    return raw_params if raw_params.is_a?(ActionController::Parameters)

    ActionController::Parameters.new(raw_params)
  end

  def set_page_header_text(is_student, is_approver)
    if is_student
      @page_title = 'Review Your Requests'
      @small_text = 'Your active (and recently closed) purchase requests.'
    elsif is_approver
      @page_title = 'Review Pending Requests'
      @small_text = "Showing #{@requests.size} purchase requests that need reviewing."
    else
      @page_title = 'Requests To Be Ordered'
      @small_text = "Showing #{@requests.size} purchase requests that need ordering."
    end
  end

  def set_searches
    @searches = [:brief_description_cont]
    @search_placeholder = 'Search purchase desc...'
  end

  def set_searches_student
    @searches = [:brief_description_or_supplier_supplier_name_cont]
    @search_placeholder = 'Search purchases/supplier...'
  end
  def set_filters(is_student)
    @filters = if is_student
                 [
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
                   }
                 ]
               else
                 [
                   {
                     label: 'CCA',
                     type: :select,
                     attribute: :cca_title_in,
                     collection: Cca.active.distinct.order(:title).pluck(:title)
                   },
                   {
                     label: 'Date Submit',
                     type: :date_range,
                     attribute: :created_at_date
                   }
                 ]
               end
  end

  def set_sorts(is_student)
    @sorts = if is_student
               [
                 ['Recently Updated', 'updated_at desc'],
                 ['Oldest Updated', 'updated_at asc'],
                 ['Recently Submitted', 'created_at desc'],
                 ['Oldest Submitted', 'created_at asc']
               ]
             else
               [
                 ['Highest Priority', 'priority_weighting desc'],
                 ['Waiting Longest', 'updated_at asc'],
                 ['Waiting Shortest', 'updated_at desc'],
                 ['Recently Submitted', 'created_at desc'],
                 ['Oldest Submitted', 'created_at asc']
               ]
             end
  end

  def load_purchase
    @purchase = Purchase.find(params[:id])
  end

  def block_if_awaiting_student_response
    return unless @purchase.awaiting_student_response?

    redirect_to @purchase,
                alert: "This request is awaiting the student's response. " \
                       'You can act on it once they have updated their submission.'
  end

  def notify_displaced_requestor(displaced_requestor_id, reason)
    NotificationService.send_to(
      notifiable: @purchase,
      users: User.find(displaced_requestor_id),
      title: 'Purchase request taken over',
      message: "Your purchase request \"#{@purchase.brief_description.truncate(80)}\" " \
               "has been taken over by #{current_user.full_name}. " \
               "Reason: #{reason}",
      priority: Priority::NOT_URGENT
    )
  end

  def notify_stage_reviewers(stage)
    roles = case stage
            when Stage::MEE_SAFETY_REVIEW then [RoleMee::SAFETY_TEAM, RoleMee::SAFETY_COORDINATOR]
            when Stage::MEE_FINANCE_REVIEW then [RoleMee::FINANCE_TEAM, RoleMee::FINANCE_COORDINATOR]
            else return
            end

    reviewers = User
                  .joins(:staff_accesses)
                  .where(staff_accesses: { role: roles, revoked_at: nil })
                  .distinct

    NotificationService.send_to(
      notifiable: @purchase,
      users: reviewers,
      title: 'Purchase Request Returned to Your Stage',
      message: "A purchase request has been sent back to #{Stage.humanise(stage)} and requires your attention.",
      priority: Priority::URGENT
    )
  end

  # Check if the current purchase would cause the CCA to overspend when reviewed.
  # Sets warning badge in view if overspend detected.
  # Also check if approving a purchase to ORDER_APPROVED would cause budget overspend
  # and give warning message about other pending requests that won't fit.
  def check_and_set_budget_warnings
    return unless @purchase&.budget

    budget = @purchase.budget
    @overage = budget.would_overspend?(@purchase.total_cost, @purchase)
    message = []

    if @overage
<<<<<<< app/controllers/purchases_controller.rb
      message = "Budget Warning: Approving this purchase would cause the budget to be exceeded by £#{format_currency(@overage)}.<br>"
=======
      message.push("Budget Warning:",  "Approving this purchase would cause the budget to be exceeded by £#{format_currency(@overage)}.")
>>>>>>> app/controllers/purchases_controller.rb
      affected_requests = budget.other_pending_requests(@purchase.total_cost, @purchase)
      if affected_requests[:count].positive?
        message.push(
          " This would prevent #{affected_requests[:count]} pending request(s)" \
                  " (total: £#{format_currency(affected_requests[:total])}) from fitting in the remaining budget."
        )
      end
      message.push("Current budget remaining: #{format_currency(@purchase.budget.remaining_budget(@purchase))}.")
    end
    message
  end

  # Send notification to finance staff if a safety-approved purchase would cause budget overspend
  # This alerts finance reviewers to the budget impact of the safety team's approval
  def notify_finance_of_budget_overspend(next_stage)
    return unless next_stage == Stage::MEE_FINANCE_REVIEW
    return unless @purchase && @purchase.budget

    budget = @purchase.budget
    overage = budget.would_overspend?(@purchase.total_cost, @purchase)

    return unless overage

    finance_reviewers = User.joins(:staff_accesses)
                            .where(
                              staff_accesses:
                                {
                                  role: [RoleMee::FINANCE_TEAM, RoleMee::FINANCE_COORDINATOR],
                                  revoked_at: nil
                                }
                            )
                            .distinct

    NotificationService.send_to(
      users: finance_reviewers,
      title: "⚠️ Budget Alert: Overspend Risk on Purchase #{@purchase.brief_description}",
      message: "A purchase request (#{@purchase.brief_description.truncate(50)}) approved by safety will cause " \
               "the CCA's budget to overspend by £#{format_currency(overage)} if financial approval is granted. " \
               "Remaining budget available: £#{format_currency(budget.remaining_budget(@purchase))}",
      priority: Priority::HIGH
    )
  end

  # Format a numeric value as currency string
  def format_currency(value)
    return '0.00' if value.nil? || value.zero?
    sprintf('%.2f', value)
  end
end
