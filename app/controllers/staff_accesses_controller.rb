# frozen_string_literal: true

# Bulk-updates an MEE staff user's role assignments.
# Used from the manage_users staff tab: admins tick/untick the
# roles they want a user to hold (safety_team, finance_team, etc.)
# and submit, which routes through `#bulk_update` here.
# Add/remove operations run inside a single DB transaction so a
# partial update cannot leave a user half-modified.
class StaffAccessesController < ApplicationController
  before_action :authenticate_user!

  # POST /staff_accesses/bulk_update. Adds new staff role rows and
  # soft deletes removed ones in one transaction. Redirects back to
  # the staff roles tab with a success flash.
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

    redirect_to users_path(tab: 'staff-roles', user_lookup: params[:user_lookup]), 
                notice: I18n.t('staff_accesses.update.success'),
                status: :see_other

  rescue ActiveRecord::RecordInvalid => e
    redirect_to users_path(tab: 'staff-roles', user_lookup: params[:user_lookup]), 
                alert: I18n.t('staff_accesses.update.failed'),
                status: :see_other
  end
end
