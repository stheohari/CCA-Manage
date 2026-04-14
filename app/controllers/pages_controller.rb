# frozen_string_literal: true

class PagesController < ApplicationController
  def home
    root_path = user_signed_in? ? "/dashboard/#{current_user.user_type}" : '/'
    redirect_to root_path
  end
end
