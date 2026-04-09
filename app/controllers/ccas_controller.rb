# frozen_string_literal: true

class CcasController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!
  before_action :set_cca, only: %i[show]

  def show
    @cca_members = @cca.users
                       .joins(academic_accesses: :team_role)
                       .merge(AcademicAccess.active)
                       .order('team_roles.id')
    result_limit = params[:per_page].present? ? params[:per_page].to_i.clamp(6, 12) : 12
    @pagy, @cca_members = pagy(@cca_members, limit: result_limit)
  end

  private

  def set_cca
    @cca = Cca.find_by(id: @cca_id)
  end

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end
end
