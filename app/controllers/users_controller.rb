# frozen_string_literal: true

# User controller defines how the users can be loaded. This includes loading
# users from MUSE
class UsersController < ApplicationController

  def index
  end

  def create
    user = User.new(user_params)
    # user = User.new(username: params[:user][:username])
    user.get_info_from_ldap
    user.save
  end
end
