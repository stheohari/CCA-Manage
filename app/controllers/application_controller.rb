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

  # Enforcing SSO Authentication for the CCA Management System
  # The system must authenticate all users via university SSO (MUSE credentials)
  # using the epiCAS gem.
  # The system must be completely inaccessible without a valid login. All pages,
  # including API endpoints, must redirect unauthenticated users to the login
  # page.
  before_action :authenticate_user!

  before_action :set_user_cca

  # Catch CanCanCan authorisation failures centrally so individual actions
  # don't each need their own rescue, and users don't see a raw 500.
  rescue_from CanCan::AccessDenied do |_exception|
    redirect_to root_path,
                alert: 'You are not authorised to perform that action.'
  end

  private

  def update_headers_to_disable_caching
    response.headers['Cache-Control'] =
      'no-cache, no-cache="set-cookie", no-store, private, proxy-revalidate'
    response.headers['Pragma'] = 'no-cache'
    response.headers['Expires'] = '-1'
  end

  # populate CCA navbar dropdown for academic leads
  def set_led_ccas
    return unless current_user&.academic_lead?
    @led_ccas = Cca.find(id: user.led_cca_ids)
  end

  def set_user_cca
    @user_cca = if current_user&.user_type == UserType::ACADEMIC
                  current_user.academic_accesses.first&.cca
                elsif current_user&.user_type == UserType::STAFF
                  Cca.active.first
                end
    session[:user_cca_id] = @user_cca&.id
  end
  def set_user_cca
    @user_cca = if current_user&.user_type == UserType::ACADEMIC
                  current_user.academic_accesses.first&.cca
                elsif current_user&.user_type == UserType::STAFF
                  Cca.active.first
                end
    session[:user_cca_id] = @user_cca&.id
  end

  def not_found
    redirect_back_or_to("/404")
  end
end
