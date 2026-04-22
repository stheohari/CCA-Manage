# frozen_string_literal: true

class CurrentCcaController < ApplicationController
  # PATCH current_cca
  def update
    cca_id = params[:cca_id]
    
    if current_user.ccas.exists?(id: cca_id)
      session[:user_cca_id] = cca_id
      cca_title = Cca.find_by(id: cca_id).title
      flash[:notice] = "Switched CCA view to #{cca_title}."
    else
      flash[:alert] = 'You do not have access to that CCA.'
    end

    # for the sake of easy site handling, send back to root page
    redirect_to root_path
  end
end