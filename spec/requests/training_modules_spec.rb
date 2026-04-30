# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Training Modules', type: :request do
  let(:admin) { create(:user, :system_admin, user_type: UserType::STAFF) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }
  let(:modules_tab_path) { assigned_trainings_path(tab: 'modules', per_page: 10) }

  describe 'GET /assigned_trainings?tab=modules' do
    before { login_as(admin, scope: :user) }

    it 'returns a successful response' do
      get modules_tab_path
      expect(response).to have_http_status(:ok)
    end

    it 'shows existing training modules' do
      TrainingModule.create!(title: 'Safety Training', description: 'Test', training_type: TrainingType::SAFETY)
      get modules_tab_path
      expect(response.body).to include('Safety Training')
    end
  end

  describe 'GET /training_modules/new' do
    before { login_as(admin, scope: :user) }

    it 'returns a successful response' do
      get new_training_module_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'POST /training_modules' do
    before { login_as(admin, scope: :user) }

    it 'creates a training module' do
      expect {
        post training_modules_path, params: { training_module: { title: 'New Module', description: 'Test description', training_type: TrainingType::CUSTOM } }
      }.to change(TrainingModule, :count).by(1)

      expect(response).to redirect_to(modules_tab_path)
    end

    it 'rejects blank title' do
      expect {
        post training_modules_path, params: { training_module: { title: '', description: 'Test', training_type: TrainingType::CUSTOM } }
      }.not_to change(TrainingModule, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'PATCH /training_modules/:id' do
    let(:training_module) { TrainingModule.create!(title: 'Old Title', description: 'Old desc', training_type: TrainingType::CUSTOM) }
    before { login_as(admin, scope: :user) }

    it 'updates the training module' do
      patch training_module_path(training_module), params: { training_module: { title: 'Updated Title' } }
      expect(training_module.reload.title).to eq('Updated Title')
      expect(response).to redirect_to(modules_tab_path)
    end
  end

  describe 'DELETE /training_modules/:id' do
    let!(:training_module) { TrainingModule.create!(title: 'To Delete', description: 'Test', training_type: TrainingType::CUSTOM) }
    before { login_as(admin, scope: :user) }

    it 'soft-deletes the training module' do
      delete training_module_path(training_module)
      expect(training_module.reload.discarded_at).not_to be_nil
      expect(response).to redirect_to(modules_tab_path)
    end
  end

  describe 'access control' do
    it 'denies student access' do
      login_as(student, scope: :user)
      get modules_tab_path
      expect(response).to redirect_to(root_path).or have_http_status(:forbidden)
    end
  end
end
