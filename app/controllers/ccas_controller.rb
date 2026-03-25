# frozen_string_literal: true

class CcasController < ApplicationController
  before_action :authenticate_user!
  before_action :set_cca, only: %i[show]

  def show; end

  private

  def set_cca
    @cca = Cca.find(id: current_user.cca_id)
  end

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end
end
