# frozen_string_literal: true

# TODO: student can sort by most urgent first?
# TODO: fix presentation of website on mac...
# TODO: sort any tests i may have screwed up
# TODO: reset all filter button?

class PurchasesController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!
  # load_and_authorize_resource except: %i[pending]

  def index
    @purchases = Purchase.all
  end

  def new
    @purchase = Purchase.new
  end

  # GET /purchases/pending
  def pending
    # students viewing their own submitted requests
    if can?(:create, Purchase)
      @q = Purchase.joins(:current_step)
                   .where(requestor: current_user.id)
                   .open_or_recently_closed
                   .ransack(params[:q])
      @q.sorts = 'updated_at desc' if @q.sorts.empty?

    # request reviewers
    elsif can?(:approve, Purchase)
      @q = Purchase.accessible_by(current_ability, :approve)
                   .joins(:current_step)
                   .merge(ApprovalStep.pending)
                   .ransack(params[:q])
      @q.sorts = 'updated_at asc' if @q.sorts.empty?

    # deny access - unauthorised
    else
      raise CanCan::AccessDenied.new(
        'You are not authorized to access this page.', :pending, Purchase)
    end

    # set results on page
    @requests = @q.result
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(5, 50) : 10
    @pagy, @requests = pagy(@requests, limit: result_limit)

    # set up page
    set_page_header_text(can?(:create, Purchase))
    set_searches(can?(:create, Purchase))
    set_filters(can?(:create, Purchase))
    set_sorts(can?(:create, Purchase))
  end

  private

  def set_page_header_text(is_student)
    if is_student
      @page_title = 'Review Your Requests'
      @small_text = "Your active purchase requests. To view, edit, or withdraw a request, click the view request button." 
    else
      @page_title = 'Review Pending Requests'
      @small_text = "Showing #{@requests.size} purchase requests that need reviewing."
    end
  end
  
  def set_searches(is_student)
    if is_student
      @searches = [:brief_description_cont]
      @search_placeholder = 'Search purchase desc...'
    else
      @searches = [:brief_description_cont]
      @search_placeholder = 'Search purchase desc...'
    end
  end

  def set_filters(is_student)
    if is_student
      @filters = [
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
      @filters = [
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
    if is_student
      @sorts = [
        ['Recently Updated', 'updated_at desc'],
        ['Oldest Updated', 'updated_at asc'],
        ['Recently Submitted', 'created_at desc'],
        ['Oldest Submitted', 'created_at asc']
      ]
    else
      @sorts = [
        ['Waiting Longest', 'updated_at asc'],
        ['Waiting Shortest', 'updated_at desc'],
        ['Recently Submitted', 'created_at desc'],
        ['Oldest Submitted', 'created_at asc']
      ]
    end
  end
end
