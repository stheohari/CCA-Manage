# frozen_string_literal: true

# Base controller for the whole app. Every other controller inherits from
# this, so anything set up here applies everywhere.
#
# It handles:
#   * Session based SSO authentication via the epiCAS gem
#   * Loading the currently selected CCA into @user_cca
#   * Cache busting headers so sensitive data is not stored client side
#   * A central rescue for CanCan::AccessDenied so users see a friendly
#     "not authorised" flash instead of a raw 500
#
# It also defines the shared list/search/sort/filter helpers that the
# manage page controllers (users, suppliers, manage CCAs, assigned
# trainings) use for their Ransack backed pages.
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
  before_action :set_current
  # Catch CanCanCan authorisation failures centrally so individual actions
  # don't each need their own rescue, and users don't see a raw 500.
  rescue_from CanCan::AccessDenied do |_exception|
    redirect_to root_path,
                alert: 'You are not authorised to perform that action.'
  end

  helper_method :current_unread_notification_count

  # Counts the user's active (unread) notifications. Cached for the request
  # so the layout can call it without firing a fresh query each time.
  # Returns 0 when no one is signed in.
  #
  # @return [Integer] number of unread notifications
  def current_unread_notification_count
    return 0 unless user_signed_in?

    @current_unread_notification_count ||= current_user.user_notifications.active.count
  end

  private

  def update_headers_to_disable_caching
    response.headers['Cache-Control'] =
      'no-cache, no-cache="set-cookie", no-store, private, proxy-revalidate'
    response.headers['Pragma'] = 'no-cache'
    response.headers['Expires'] = '-1'
  end

  # Loads the user's currently selected CCA into @user_cca. Picks from the
  # session first so the choice survives page changes, then falls back to
  # their first academic access if no session value is set. Staff users
  # and users with no CCAs end up with @user_cca = nil.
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

  # Set the model Current's user attribute so the user can be accessed in models
  # Read more about it in Model#Current
  def set_current
    Current.user = current_user
  end

  def not_found
    redirect_back_or_to("/404")
  end
  
  # Builds the Ransack query hash for a page that has tabs (and so might
  # have multiple search bars). Merges typed values from `search_query`
  # into the right Ransack key, handling both the raw query and a
  # whitespace stripped version so "12 34" matches "1234" too.
  #
  # @return [Hash] Ransack `q` hash ready to pass to `.ransack(...)`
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
