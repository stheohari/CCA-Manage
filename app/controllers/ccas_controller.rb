# frozen_string_literal: true

# Handles CCA team information pages.
# Show action displays CCA description, members with roles, and risk assessment link.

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
