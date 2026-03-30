# frozen_string_literal: true

# TODO: student can sort by most urgent first
# TODO: student fix status filter
# TODO: student declined or order_placed requests are hidden if it's been longer than 7 days
# TODO: add more filters to both

class PurchasesController < ApplicationController
  def index
    @purchases = Purchase.all
  end

  def new
    @purchase = Purchase.new
  end

  def pending
    if current_user.student?
      @q = Purchase.joins(:current_step)
                   .where(requestor: current_user.id)
                   .ransack(params[:q])     
    else
      # i feel like this isn't how it should be done, but i got confused about
      # the permissions and whatever, so it can stay like this for now.
      review_stage = get_stage_for_staff_review(current_user.staff_accesses.active)
      @q = Purchase.joins(:approval_steps)
                   .where(approval_steps: { stage: review_stage, reviewer_action: nil })
                   .ransack(params[:q])
    end

    # @q = Purchase.ransack(params[:q])
    @q.sorts = 'updated_at asc' if @q.sorts.empty?

    @requests = @q.result
    @pagy, @requests = pagy(@requests, limit: 10)

    set_page_header_text(current_user.student?)

    set_searches
    set_filters
    set_sorts
  end

  private

  def get_stage_for_staff_review(access_list)
    access_list.each do |access|
      staff_role = access.role
      if ['safety_team', 'safety_coordinator'].include?(staff_role)
        return Stage::MEE_SAFETY_REVIEW
      elsif ['finance_team', 'finance_coordinator'].include?(staff_role)
        return Stage::MEE_FINANCE_REVIEW
      end
    end
  end

  def set_page_header_text(is_student)
    if is_student
      @page_title = 'Review Your Requests'
      @small_text = "Showing #{@requests.size} open purchase requests made by you." 
    else
      @page_title = 'Review Pending Requests'
      @small_text = "Showing #{@requests.size} purchase requests that require your review."
    end
  end
  
  def set_searches
    if current_user.student?
      @searches = [:brief_description_cont]
      @search_placeholder = 'Search purchase desc...'
    else
      @searches = [:brief_description_cont]
      @search_placeholder = 'Search purchase desc...'
    end
  end

  def set_filters
    if current_user.student?
      @filters = [
        {
          label: 'Status',
          type: :select,
          attribute: :current_step_stage_in,
          collection: ApprovalStep.distinct.order(:stage).pluck(:stage)
        }
      ]
    else
      @filters = [
        {
          label: 'CCA',
          type: :select,
          attribute: :cca_title_in,
          collection: Cca.active.distinct.order(:title).pluck(:title)
        }
      ]
    end
  end

  def set_sorts
    if current_user.student?
      @sorts = [
        ['Recently Updated', 'updated_at desc'],
        ['Oldest Updated', 'updated_at asc'],
        ['Recently Created', 'created_at desc'],
        ['Oldest Created', 'created_at asc']
      ]
    else
      @sorts = [
        ['Waiting Longest', 'updated_at asc'],
        ['Waiting Shortest', 'updated_at desc'],
        ['Recently Created', 'created_at desc'],
        ['Oldest Created', 'created_at asc']
      ]
    end
  end
end
