# frozen_string_literal: true

class StaffAccessesController < ApplicationController
  before_action :authenticate_user!

  # POST method
  def bulk_update
    authorize! :manage, StaffAccess

    staff_user = User.find(params[:user_id])

    StaffAccess.transaction do
      # destroy any roles to be removed
      if params[:remove_access_ids].present?
        staff_user.staff_accesses
                  .where(id: params[:remove_access_ids])
                  .each(&:destroy!)
      end

      # add any roles to be added
      if params[:add_roles].present?
        params[:add_roles].each do |role|
          staff_user.staff_accesses.create!(
            role: role, 
            assigned_by_id: current_user.id
          )
        end
      end
    end

    redirect_to users_path(list_params: list_params, username: params[:username]), 
                notice: I18n.t('staff_accesses.update.success'),
                status: :see_other

  rescue ActiveRecord::RecordInvalid => e
    redirect_to users_path(list_params: list_params, username: params[:username]), 
                alert: I18n.t('staff_accesses.update.failed'),
                status: :see_other
  end

  private

  def list_params
    {
      q: params[:q]&.to_unsafe_h,
      page: params[:page],
      per_page: params[:per_page] || 10,
      tab: 'staff-roles'
    }.compact_blank
  end

  helper_method :list_params
end
