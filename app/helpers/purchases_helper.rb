# frozen_string_literal: true

# Display + derivation helpers for the purchase pages.
# Used by purchases/show, purchases/pending, and the CCA-purchases
# partials.
#
# `get_time_waiting` formats elapsed time as "Xd Yh Zm".
# `get_total_cost` sums the items on a purchase including VAT.
# `get_recent_editor` works out who last touched a request and what
# kind of action it was (review, edit, item change), used in the
# pending list to show the latest activity.
# `get_stage_info_for_pending` and `get_pending_request_info` return
# colour/icon/message tuples for the pending-list status badge.
module PurchasesHelper
  # get the time a request has been waiting in 0d 0h 0m format
  def get_time_waiting(submission_date)
    total_mins = ((Time.current - submission_date) / 60).to_i
    hours, mins = total_mins.divmod(60)
    days, hours = hours.divmod(24)

    "#{days}d #{hours}h #{mins}m"
  end

  # get the total cost of a purchase
  def get_total_cost(purchase_items)
    total = 0
    purchase_items.each do |item|
      total += item.total_cost
    end
    return total
  end

  # finds the name and user type of the person who made the most recent changes
  #   to a purchase request (i.e. reviewed or edited)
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

  # Returns metadata for rendering the purchase timeline. Filters out stages
  # that don't apply to this purchase, then tags each remaining stage with
  # its status (:completed, :current, or :future) relative to current_step.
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

  # get the message shown on the student 'your request' page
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

  # get the background, subtext, and icon for the student 'your requests' page
  # awaiting response relies on the previous step so have to pass in separate param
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

  # humanise, but slightly different to the way that the enum provides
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
