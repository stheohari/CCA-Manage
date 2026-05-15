# frozen_string_literal: true

# View layer helpers used across the purchases pages.
# Covers time elapsed formatting, total cost aggregation, recent editor
# lookups, timeline metadata for the request progress widget, and the
# status pill (icon + colour + label) shown on student dashboards and
# pending request lists.
module PurchasesHelper
  # Formats how long a purchase request has been waiting, in `Xd Yh Zm`
  # form (e.g. "2d 4h 17m"). Used on pending request rows so reviewers can
  # see how long something has been sitting.
  #
  # @param submission_date [Time, DateTime] when the request was submitted
  # @return [String] elapsed-time string in `Xd Yh Zm` format
  def get_time_waiting(submission_date)
    total_mins = ((Time.current - submission_date) / 60).to_i
    hours, mins = total_mins.divmod(60)
    days, hours = hours.divmod(24)

    "#{days}d #{hours}h #{mins}m"
  end

  # Sums total_cost across an enumerable of items (each item handles its
  # own VAT internally). Used in views that need a single total figure for
  # a purchase.
  #
  # @param purchase_items [Enumerable<Item>] the items to sum
  # @return [Numeric] sum of total_cost across the given items
  def get_total_cost(purchase_items)
    total = 0
    purchase_items.each do |item|
      total += item.total_cost
    end
    return total
  end

  # Finds the most recent person who touched a purchase request. Either a
  # reviewer who acted on it, or a user who edited the purchase/its items.
  # Returns a string like "Anna P. (You)"/"Anna P. (Requestor)"/"Anna P.
  # (Staff)". Falls back to "Unknown" if no recent activity exists or if
  # the recorded actor has since been deleted.
  #
  # @param purchase [Purchase] the purchase to look up the editor for
  # @return [String] `"Name (Role)"` or `"Unknown"`
  def get_recent_editor(purchase)
    recent_actions = [
      purchase.approval_steps.select { |s| s.reviewer_id.present? }.max_by(&:updated_at),
      purchase.purchase_logs.max_by(&:updated_at),
      purchase.items.flat_map(&:item_logs).max_by(&:updated_at)
    ].compact

    recent = recent_actions.max_by(&:updated_at)

    return 'Unknown' unless recent

    editor = recent.is_a?(ApprovalStep) ? recent.reviewer : recent.creator

    return 'Unknown' unless editor

    user_msg = if editor.user_type == UserType::ACADEMIC
                 editor.id == purchase.requestor_id ? 'Requestor' : 'Academic'
               else
                 editor.id == current_user.id ? 'You' : 'Staff'
               end

    "#{editor.name_with_initial} (#{user_msg})"
  end

  # Returns metadata for rendering the purchase progress timeline. Filters
  # out stages that do not apply to this purchase (hides UNABLE_TO_ORDER
  # unless the purchase is currently in that stage; hides ORDER_PLACED if
  # the purchase is stopped at UNABLE_TO_ORDER), then tags each remaining
  # stage with its status relative to current_step:
  #
  # - `:completed` for stages before the current one
  # - `:current` for the current step's stage
  # - `:future` for stages after the current one
  #
  # @param current_step [ApprovalStep] the purchase's current approval step
  # @return [Array<Hash{Symbol => String, Symbol}>] one hash per visible
  #   stage with keys `:name` (humanised label) and `:status` symbol
  def timeline_stages_for(current_step)
    visible = Stage.values.reject do |stage|
      (stage == Stage::UNABLE_TO_ORDER && current_step.stage != Stage::UNABLE_TO_ORDER) ||
        (stage == Stage::ORDER_PLACED && current_step.stage == Stage::UNABLE_TO_ORDER)
    end
    current_idx = visible.index(current_step.stage)

    visible.each_with_index.map do |stage, i|
      status = if i < current_idx then :completed
               elsif i == current_idx then :current
               else :future
               end
      { name: Stage.humanise(stage), status: status }
    end
  end

  # Composes the description shown on a student's pending request row.
  # Branches on whether the student is being asked for changes, whether
  # the step is still pending (and at which stage), or whether the request
  # was declined.
  #
  # @param step [ApprovalStep] the purchase's current approval step
  # @param date_created [Time, DateTime] the purchase's submission date
  # @param awaiting_response [Boolean] true if the reviewer requested more
  #   info and the student has not yet responded
  # @return [String] HTML-safe descriptive sentence for the row
  def get_pending_request_info(step, date_created, awaiting_response: false)
    date_str = get_date_long(date_created)
    reviewer = "#{get_name_of_stage(step.stage)}"
    if awaiting_response
      return "Purchase request made on #{date_str} has been marked as needing changes by #{reviewer}.
              Please edit the request soon in order to progress the purchase.".html_safe
    end
    status_message = if step.pending?
      case step.stage
      when 'order_approved'
        "is waiting to be ordered by #{reviewer}."
      when 'order_placed'
        "has been ordered by #{reviewer}."
      else
        "is currently awaiting review by #{reviewer}."
      end
    elsif step.reviewer_action == 'decline'
      "has been declined and closed by #{reviewer}. For more information, please go to the request."
    end

    "Purchase request made on #{date_str} #{status_message}".html_safe
  end

  # Returns a three element array describing the visual status used
  # on the student "your requests" page: a CSS status class, a short
  # user-facing label, and a bootstrap icon name. Has a built-in safety
  # net so the view never receives nil and crashes.
  #
  # @param step [ApprovalStep] the purchase's current approval step
  # @param awaiting_response [Boolean] true if the reviewer requested more
  #   info and the student has not yet responded
  # @return [Array(String, String, String)] `[css_class, label, icon_name]`
  def get_stage_info(step, awaiting_response: false)
    return ['warning', 'Changes Required', 'exclamation-triangle-fill'] if awaiting_response
    if step.stage == 'order_placed'
      ['ordered', 'Order Placed', 'bag-check-fill']
    elsif step.pending?
      if step.stage == 'order_approved'
        ['approved', 'Purchase Pending', 'cart-fill']
      else
        ['pending', 'Review Pending', 'clock-fill']
      end
    elsif step.reviewer_action == 'decline'
      ['declined', 'Request Declined', 'x-lg']
    elsif step.reviewer_action == 'withdraw'
      ['declined', 'Withdrawn', 'arrow-return-left']
    else
      # Safety net: never let the helper return nil and crash the view.
      ['pending', 'Status Unknown', 'question-circle']
    end
  end

  # Variant of {#get_stage_info} used on the pending requests reviewer
  # views. Uses a different palette (neutral/positive/informative/
  # negative) and slightly different icons; otherwise the branching
  # logic mirrors {#get_stage_info}.
  #
  # @param step [ApprovalStep] the purchase's current approval step
  # @param awaiting_response [Boolean] true if the reviewer requested more
  #   info and the student has not yet responded
  # @return [Array(String, String, String), nil] `[tone, label, icon_name]`
  #   or nil if the step isn't in a state this helper handles
  def get_stage_info_for_pending(step, awaiting_response: false)
    return ['neutral', 'Changes Required', 'exclamation-circle'] if awaiting_response
    if step.stage == 'order_placed'
      ['positive', 'Order Placed', 'bag-check-fill']
    elsif step.pending?
      if step.stage == 'order_approved'
        ['informative', 'Purchase Pending', 'cart']
      else
        ['informative', 'Review Pending', 'clock-fill']
      end
    elsif step.reviewer_action == 'decline'
      ['negative', 'Request Declined', 'x-circle']
    end
  end

  private

  # Maps a Stage value to the human label of the role responsible at that
  # stage (e.g. "MEE Safety", "MEE Finance", "a CCA technician").
  # Different from {Stage.humanise} because it focuses on WHO acts, not
  # the name of the stage itself.
  #
  # @param stage [String] a Stage value (e.g. `Stage::MEE_SAFETY_REVIEW`)
  # @return [String] short label of the role that acts at this stage
  def get_name_of_stage(stage)
    case stage
    when 'mee_safety_review'
      'MEE Safety'
    when 'mee_finance_review'
      'MEE Finance'
    when 'order_approved', 'order_placed'
      'a CCA technician'
    else
      'reviewer not found'
    end
  end
end
