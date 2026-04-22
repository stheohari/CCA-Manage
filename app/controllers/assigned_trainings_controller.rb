# frozen_string_literal: true

# Assign training to students and mark completion (REQ-32, REQ-33).
# Safety team marks safety training. Administrative staff mark finance training.
class AssignedTrainingsController < ApplicationController
  before_action :set_user, except: %i[index]

  def index
    @assigned_trainings = AssignedTraining.active
                                          .includes(:training_module)
                                          .order('training_modules.title')
    authorize! :read, AssignedTraining
  end

  def new
    @assigned_training = @user.assigned_trainings.build
    authorize! :create, @assigned_training
    @available_modules = available_training_modules
  end

  def create
    @assigned_training = @user.assigned_trainings.build(assigned_training_params)
    @assigned_training.creator = current_user
    authorize! :create, @assigned_training

    if @assigned_training.save
      redirect_to user_assigned_trainings_path(@user), notice: 'Training assigned.'
    else
      @available_modules = available_training_modules
      render :new, status: :unprocessable_content
    end
  end

  def mark_complete
    @assigned_training = @user.assigned_trainings.find_by!(
      training_id: params[:id]
    )
    authorize! :mark_complete, @assigned_training

    @assigned_training.mark_complete!(marked_by: current_user)
    redirect_to user_assigned_trainings_path(@user), notice: 'Training marked as complete.'
  end

  def destroy
    @assigned_training = @user.assigned_trainings.find_by!(
      training_id: params[:id]
    )
    authorize! :destroy, @assigned_training

    @assigned_training.destroy
    redirect_to user_assigned_trainings_path(@user), notice: 'Training assignment removed.'
  end

  private

  def set_user
    @user = User.find(params[:user_id])
  end

  def assigned_training_params
    params.expect(assigned_training: [:training_id])
  end

  def available_training_modules
    already_assigned = @user.assigned_trainings.active.pluck(:training_id)
    TrainingModule.active.where.not(id: already_assigned).order(:title)
  end
end
