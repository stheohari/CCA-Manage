# frozen_string_literal: true

# Handles static pages: home (dashboard) and accessibility statement.
# The accessibility page is publicly accessible without authentication.

class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:accessibility]

  def home
    @dashboard_path = user_signed_in? ? "/dashboard/#{current_user.user_type}" : '/'
    redirect_to @dashboard_path
  end

  def accessibility; end
end
