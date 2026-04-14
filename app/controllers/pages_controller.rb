# frozen_string_literal: true

class PagesController < ApplicationController
  def home
    root_path = "/dashboard/#{current_user.user_type}"
    redirect_to root_path if user_signed_in?
  end
end
