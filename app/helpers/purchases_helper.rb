# frozen_string_literal: true

module PurchasesHelper
  # get the time a request has been waiting in 0d 0h 0m format
  def get_time_waiting(submission_date)
    total_mins = ((Time.current - submission_date) / 60).to_i
    hours, mins = total_mins.divmod(60)
    days, hours = hours.divmod(24)

    "#{days}d #{hours}h #{mins}m"
  end
end
