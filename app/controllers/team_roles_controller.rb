# frozen_string_literal: true

# Manages CCA team-role definitions (Student, Finance Officer, Safety
# Officer, Project Lead, plus any custom roles).
# Used from the manage_ccas index/show pages to add, edit, or
# remove role types that can then be assigned to CCA members.
# Only system administrators can manage these.
class TeamRolesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_team_role, only: %i[show edit update destroy]

  # GET /team_roles/:id. Renders the team role detail modal.
  def show
    authorize! :read, TeamRole
  end

  # GET /team_roles/:id/edit. Renders the inline edit modal for a
  # role's name and type.
  def edit
    authorize! :edit, TeamRole
  end

  # PATCH /team_roles/:id. Saves the edited role. Re-renders the form
  # with errors if validation fails.
  def update
    authorize! :edit, TeamRole
    
    if @team_role.update(team_role_params)
      redirect_to manage_ccas_path(list_params), 
                  notice: I18n.t('team_roles.update.success'),
                  status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # GET /team_roles/new. Renders the create role modal with empty
  # defaults.
  def new
    authorize! :create, TeamRole
    @team_role = TeamRole.new
  end

  # POST /team_roles. Creates a new role. Falls back to re-rendering
  # the new modal with errors on validation failure.
  def create
    authorize! :create, TeamRole

    @team_role = TeamRole.new(team_role_params)
    if @team_role.save
      redirect_to manage_ccas_path(list_params),
                  notice: I18n.t('team_roles.create.success'),
                  status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  # DELETE /team_roles/:id. Soft deletes the role. Members currently
  # holding it have their team_role_id nullified via the foreign key.
  def destroy
    authorize! :destroy, TeamRole

    # find all the users with that role
    accesses = AcademicAccess.active.where(team_role_id: @team_role.id)
    accesses.each do |access|
      access.destroy!

      # get the basic student role
      student_role_id = TeamRole.active
                                .where(role_type: RoleTypeAcademic::STUDENT)
                                .where(role_name: 'Student')
                                .first&.id
      if not student_role_id.present?
        student_role = TeamRole.create!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
        student_role_id = student_role.id
      end

      # assign their new team role (student)
      AcademicAccess.create!(
        cca_id: access.cca_id, 
        assigned_by_id: current_user.id, 
        user_id: access.user_id, 
        team_role_id: student_role_id
      )
    end

    # only then destroy the team role
    @team_role.destroy!
    redirect_to manage_ccas_path(list_params),
                notice: I18n.t('team_roles.delete.success'),
                status: :see_other
  end

  private

  def set_team_role
    @team_role = TeamRole.find(params.expect(:id))
  end

  def team_role_params
    params.expect(team_role: %i[role_name role_type])
  end

  def list_params
    {
      q: params[:q]&.to_unsafe_h,
      page: params[:page],
      tab: 'team-roles'
    }.compact_blank
  end

  helper_method :list_params
end
