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

  before_action :apply_global_search_query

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

  # used by academic users
  def set_user_cca
    if current_user&.user_type == UserType::ACADEMIC && 
      current_user.ccas.present? && current_user.academic_accesses.present?
      @user_cca = current_user.ccas.find_by(id: session[:user_cca_id]) ||
                  current_user.academic_accesses.first&.cca
    else
      @user_cca = nil
    end

    session[:user_cca_id] = @user_cca&.id
  end

  def not_found
    redirect_back_or_to("/404")
  end

  # standardises the search parameter so that it doesn't show as a filter badge
  def apply_global_search_query
    return if params[:search_query].blank? || @searches.blank?

    # check that params[:q] actually exists, or make a new hash if it doesn't
    params[:q] ||= {}
    
    # inject the search params as search_query into the url
    params[:q][@searches] = params[:search_query]
  end

  # sorts out issue with multiple search bars on a page (tabs) + reworked search bar
  def global_search_params
    # get existing filters or make a new hash
    base_filters = params.fetch(:q, {}).to_unsafe_h

    # merge in typed searches
    if params[:search_query].present? && @searches.present?
      ransack_key = @searches.join('_or_').to_s.sub('_cont', '_cont_any')
      raw_query = params[:search_query].squish
      clean_query = params[:search_query].delete(' ')
      base_filters[ransack_key] = [raw_query, clean_query].uniq
    end

    base_filters
  end
end
