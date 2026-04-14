# frozen_string_literal: true

class DashboardController < ApplicationController
  def academic
    redirect_to root_path unless current_user.user_type == 'academic'
    # Landing page after login:
    #   purchase requests with status badges,
    #   CCA team,
    #   training status,
    #   submit button (if trained),
    #   notifications,
    #   tasks needing attention.

    set_values
  end

  def staff
    redirect_to root_path unless current_user.user_type == 'staff'
  end

  private

  def set_values
  end
end
