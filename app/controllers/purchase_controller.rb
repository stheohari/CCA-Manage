class PurchaseController < ApplicationController

  def index
    @purchases = Purchase.all
  end

  def new
    @user_ccas = AcademicAccess.where(user_id: current_user.id)

    @purchase = Purchase.new

  end
end
