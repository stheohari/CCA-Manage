# frozen_string_literal: true

module PurchasesHelper
  # get the time a request has been waiting in 0d 0h 0m format
  def get_time_waiting(submission_date)
    total_mins = ((Time.current - submission_date) / 60).to_i
    hours, mins = total_mins.divmod(60)
    days, hours = hours.divmod(24)

    "#{days}d #{hours}h #{mins}m"
  end

  def get_pending_request_info(request)
    # if action.present?

    # else
    #   stage_info = "is currently awaiting review by"

    # no reviewer_action:
    # is currently awaiting review by approvalstep.stage

    # reviewer_action is decline:
    # has been declined by approvalstep.stage. Please see the full request for the reason.

    # reviewer_action is request_more_info:
    # has been marked as requiring a revision by approvalstep.stage. Please amend the request soon in order to progress the purchasing process.

    "Purchase request submitted on #{request.created_at} #{stage_info}."
  end
end
