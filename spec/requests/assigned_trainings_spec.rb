# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Assigned Trainings', type: :request do
  let(:safety_staff) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:technician) { create(:user, :cca_technician, user_type: UserType::STAFF) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }
  let(:team_role) { create(:team_role) }
  let(:cca) { create(:cca) }
  let(:training_module) { TrainingModule.create!(title: 'Finance', description: 'Finance training') }

  before do
    AcademicAccess.create!(user: student, cca: cca, team_role: team_role, assigned_by: technician)
  end

  describe 'PATCH /users/:user_id/assigned_trainings/:id/mark_complete' do
    let!(:assignment) do
      AssignedTraining.create!(
        user: student, training_module: training_module,
        creator: technician
      )
    end

    it 'technician can mark training as complete' do
      login_as(technician, scope: :user)
      patch mark_complete_user_assigned_training_path(student, training_module.id)
      assignment.reload
      expect(assignment.completed_at).not_to be_nil
      expect(response).to redirect_to(user_assigned_trainings_path(student))
    end

    it 'safety staff can mark training as complete' do
      login_as(safety_staff, scope: :user)
      patch mark_complete_user_assigned_training_path(student, training_module.id)
      assignment.reload
      expect(assignment.completed_at).not_to be_nil
    end

    it 'student cannot mark training as complete' do
      login_as(student, scope: :user)
      patch mark_complete_user_assigned_training_path(student, training_module.id)
      expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
    end
  end

  describe 'access control' do
    it 'denies student access to training index' do
      login_as(student, scope: :user)
      get user_assigned_trainings_path(student)
      expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
    end
  end
end
