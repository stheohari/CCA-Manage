# frozen_string_literal: true

# Training type management (REQ-34).
# System administrators can create new training types.
class TrainingModulesController < ApplicationController
  load_and_authorize_resource

  def index
    @training_modules = TrainingModule.active.order(:title)
  end

  def new
    @training_module = TrainingModule.new
  end

  def create
    @training_module = TrainingModule.new(training_module_params)
    if @training_module.save
      redirect_to training_modules_path, notice: 'Training type created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @training_module.update(training_module_params)
      redirect_to training_modules_path, notice: 'Training type updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @training_module.destroy
    redirect_to training_modules_path, notice: 'Training type removed.'
  end

  private

  def training_module_params
    params.require(:training_module).permit(:title, :description)
  end
end
