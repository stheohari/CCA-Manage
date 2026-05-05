# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Assigned Trainings', type: :request do
  let(:safety_staff) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:technician) { create(:user, :cca_technician, user_type: UserType::STAFF) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }
  let(:team_role) { create(:team_role) }
  let(:cca) { create(:cca) }
  let(:finance_module) { TrainingModule.create!(title: 'Finance', description: 'Finance training', training_type: TrainingType::FINANCE) }
  let(:safety_module) { TrainingModule.create!(title: 'Safety', description: 'Safety training', training_type: TrainingType::SAFETY) }

  before do
    AcademicAccess.create!(user: student, cca: cca, team_role: team_role, assigned_by: technician)
  end

  describe 'PATCH assigned_trainings/:id/mark_complete' do
    let!(:assignment_finance) do
      AssignedTraining.create!(
        user: student, training_module: finance_module,
        creator: technician
      )
    end
    let!(:assignment_safety) do
      AssignedTraining.create!(
        user: student, training_module: safety_module,
        creator: technician
      )
    end

    it 'technician can mark training as complete' do
      login_as(technician, scope: :user)
      patch mark_complete_assigned_training_path(id: finance_module.id, user_id: student.id)
      assignment_finance.reload
      expect(assignment_finance.completed_at).not_to be_nil
      expect(response).to redirect_to(assigned_trainings_path)
    end

    it 'safety staff can mark training as complete' do
      login_as(safety_staff, scope: :user)
      patch mark_complete_assigned_training_path(id: safety_module.id, user_id: student.id)
      assignment_safety.reload
      expect(assignment_safety.completed_at).not_to be_nil
      expect(response).to redirect_to(assigned_trainings_path)
    end

    it 'student cannot mark training as complete' do
      login_as(student, scope: :user)
      patch mark_complete_assigned_training_path(id: finance_module.id, user_id: student.id)
      expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
    end
  end

  describe 'access control' do
    it 'denies student access to training index' do
      login_as(student, scope: :user)
      get assigned_trainings_path
      expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
    end
  end
end
