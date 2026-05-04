# frozen_string_literal: true

# Training type management (REQ-34).
# System administrators can create new training types.
class TrainingModulesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_training_module, only: %i[show edit update destroy]

  def show
    authorize! :read, TrainingModule
  end

  def edit
    authorize! :edit, TrainingModule
  end

  def update
    authorize! :edit, TrainingModule
    
    if @training_module.update(training_module_params)
      redirect_to assigned_trainings_path(list_params), 
                  notice: I18n.t('training_modules.update.success'),
                  status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def new
    authorize! :create, TrainingModule
    @training_module = TrainingModule.new
  end

  def create
    authorize! :create, TrainingModule

    @training_module = TrainingModule.new(training_module_params)
    if @training_module.save
      redirect_to assigned_trainings_path(list_params),
                  notice: I18n.t('training_modules.create.success'),
                  status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    authorize! :destroy, TrainingModule

    # find all the users with that assigned training
    assigned_trainings = AssignedTraining.active.where(training_id: @training_module.id)
    assigned_trainings.each do |training|
      training.destroy!
    end

    # only then destroy the module
    @training_module.destroy!
    redirect_to assigned_trainings_path(list_params),
                notice: I18n.t('training_modules.delete.success'),
                status: :see_other
  end

  private

  def set_training_module
    @training_module = TrainingModule.find(params.expect(:id))
  end

  def training_module_params
    params.expect(training_module: %i[title description training_type])
  end

  def list_params
    {
      q: params[:q]&.to_unsafe_h,
      page: params[:page],
      per_page: params[:per_page] || 10,
      tab: 'modules'
    }.compact_blank
  end

  helper_method :list_params
end
