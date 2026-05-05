# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Current CCA', type: :request do
  let(:cca1) { create(:cca, title: 'Formula Student') }
  let(:cca2) { create(:cca, title: 'Sheffield Bionics') }
  let(:other_cca) { create(:cca, title: 'Out of bounds') }
  let(:user) { create(:user, user_type: UserType::ACADEMIC) }
  let(:team_role) { create(:team_role) }

  before do
    AcademicAccess.create!(user: user, cca: cca1, team_role: team_role, assigned_by: user)
    AcademicAccess.create!(user: user, cca: cca2, team_role: team_role, assigned_by: user)
    login_as(user, scope: :user)
  end

  describe 'PATCH /current_cca' do
    it 'switches to a CCA the user belongs to' do
      patch current_cca_path, params: { cca_id: cca2.id }
      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(flash[:notice]).to include('Switched CCA view to')
    end

    it 'rejects switch to a CCA the user is not a member of' do
      patch current_cca_path, params: { cca_id: other_cca.id }
      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(flash[:alert]).to include('do not have access')
    end

    it 'rejects switch with an invalid cca_id' do
      patch current_cca_path, params: { cca_id: 999_999 }
      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(flash[:alert]).to be_present
    end
  end
end
