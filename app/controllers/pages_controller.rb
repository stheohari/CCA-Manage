# frozen_string_literal: true

class PagesController < ApplicationController
  def home
    @dashboard_path = user_signed_in? ? "/dashboard/#{current_user.user_type}" : '/'
    redirect_to @dashboard_path
  end
end
