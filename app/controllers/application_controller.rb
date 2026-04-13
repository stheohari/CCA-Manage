# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Pagy::Method

  # Prevent CSRF attacks by raising an exception.
  # For APIs, you may want to use :null_session instead.
  protect_from_forgery with: :exception

  # Disabling caching will prevent sensitive information being stored in the
  # browser cache. If your app does not deal with sensitive information then it
  # may be worth enabling caching for performance.
  before_action :update_headers_to_disable_caching

  # Enforcing SSO Authentication for the CCA Management System (REQ-01 and
  # REQ-02)
  # The system must authenticate all users via university SSO (MUSE credentials)
  # using the epiCAS gem.
  # The system must be completely inaccessible without a valid login. All pages,
  # including API endpoints, must redirect unauthenticated users to the login
  # page.
  before_action :authenticate_user!

  before_action :set_cca_ids

  private

  def update_headers_to_disable_caching
    response.headers['Cache-Control'] =
      'no-cache, no-cache="set-cookie", no-store, private, proxy-revalidate'
    response.headers['Pragma'] = 'no-cache'
    response.headers['Expires'] = '-1'
  end

  # get the relevant CCA ids (this will change, temp)
  def set_cca_ids
    return unless current_user

    if current_user.student?
      @cca_id = current_user.cca_ids.first
    elsif current_user.academic_lead?
      @cca_id = current_user.led_cca_ids.first
    end
  end
  def not_found
    redirect_back_or_to("/404")
  end
end
