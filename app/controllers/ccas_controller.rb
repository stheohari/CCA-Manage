# frozen_string_literal: true

class CcasController < ApplicationController
  before_action :authenticate_user!
  before_action :set_cca, only: %i[show]

  def show
    @cca_members = @cca.users
                       .joins(academic_accesses: :team_role)
                       .merge(AcademicAccess.active)
                       .order('team_roles.id')
  end

  private

  def set_cca
    @cca = Cca.find_by(id: @cca_id)
  end

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end
end
