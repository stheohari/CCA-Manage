# frozen_string_literal: true

# Handles static pages: home (dashboard) and accessibility statement.
# The accessibility page is publicly accessible without authentication.

class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:accessibility]

  def home
    return redirect_to('/') unless user_signed_in?

    if can?(:read, :global_manager_dashboard)
      @dashboard_path = global_manager_dashboard_index_path
    else
      @dashboard_path =
        case current_user.user_type
        when UserType::ACADEMIC then academic_dashboard_index_path
        when UserType::STAFF    then staff_dashboard_index_path
        when UserType::NONE     then none_dashboard_index_path
        else '/'
        end
    end
    redirect_to @dashboard_path
  end

  def accessibility; end
end
