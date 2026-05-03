# frozen_string_literal: true

class ManageCcasController < ApplicationController
  include Pagy::Method
  before_action :authenticate_user!

  def index
    authorize! :manage, Cca
  end
end