# frozen_string_literal: true

class CcasController < ApplicationController
  before_action :authenticate_user!
  before_action :set_cca, only: %i[show]

  def show
    respond_to do |format|
      format.html
      format.xlsx {

        @cca.users
            .joins(academic_accesses: :team_role)
            .merge(AcademicAccess.active)
            .order('team_roles.id')

        Item.active
            .joins(purchase: :approval_steps)
            .where(approval_steps: { stage: Stage::ORDER_PLACED })
            .includes(:item_categories, purchase: [:supplier, :cca])
            .ransack(params[:q])

        @items = Item.active
                     .where(purchase.cca: @cca)

        response.headers[
          'Content-Disposition'
        ] = 'attachment; filename=cca.xlsx'
      }
    end
  end

  private

  def set_cca
    @cca = Cca.find(id: current_user.cca_id)
  end

  def cca_params
    params.expect(cca: %i[title description risk_assessment_url])
  end
end
