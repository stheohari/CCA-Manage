# frozen_string_literal: true

# Renders the custom 404 and 500 error pages.
# Skips the SSO and CCA before-actions so error pages stay reachable
# even when authentication is broken.
# Uses the `error` layout, not the standard application layout.
class ErrorsController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :set_user_cca
  layout 'error'

  # GET /404. Renders the custom not found page with a 404 status.
  def not_found
    render status: :not_found
  end

  # GET /500. Renders the custom server error page with a 500 status.
  def internal_server_error
    render status: :internal_server_error
  end
end