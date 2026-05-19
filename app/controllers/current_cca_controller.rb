# frozen_string_literal: true

# Handles the "switch CCA view" dropdown in the layout for users who
# belong to more than one CCA.
# Updates the session-stored `user_cca_id` so subsequent requests load
# the chosen CCA's budgets/purchases.
#
# Verifies the user actually has access to the requested CCA before
# switching, falling back with a flash alert if not.
class CurrentCcaController < ApplicationController
  # PATCH /current_cca. Sets the session's CCA id to the requested one
  # if the user is a member, then redirects to the dashboard. Falls
  # through with an alert otherwise.
  def update
    cca_id = params[:cca_id]
    
    if current_user.ccas.exists?(id: cca_id)
      session[:user_cca_id] = cca_id
      cca_title = Cca.find_by(id: cca_id).title
      flash[:notice] = "Switched CCA view to #{cca_title}."
    else
      flash[:alert] = 'You do not have access to that CCA.'
    end

    # for easy site handling, send back to the root page
    redirect_to root_path
  end
end