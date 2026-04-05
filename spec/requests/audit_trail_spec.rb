# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Audit Trail', type: :request do
  let(:cca) { create(:cca) }
  let(:other_cca) { create(:cca) }
  let(:budget) { create(:budget, cca: cca) }
  let(:supplier) { create(:supplier) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }
  let(:safety_reviewer) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:finance_reviewer) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }
  let(:technician) { create(:user, :cca_technician, user_type: UserType::STAFF) }
  let(:system_admin) { create(:user, :system_admin, user_type: UserType::STAFF) }

  let(:purchase) do
    p = Purchase.create!(
      requestor: student, cca: cca, supplier: supplier,
      budget: budget, brief_description: 'Engine parts', purpose: 'Project build'
    )
    p.submit!(user: student)
    p.transition_to!(
      next_stage: Stage::MEE_FINANCE_REVIEW,
      reviewer: safety_reviewer,
      action: ReviewerAction::APPROVE,
      comment: 'Safety checks passed'
    )
    p
  end

  describe 'GET /audit_trail' do
    # ================================================================
    # Access control
    # ================================================================
    context 'as safety staff' do
      before { login_as(safety_reviewer, scope: :user) }

      it 'returns a successful response' do
        purchase
        get audit_trail_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'as finance staff' do
      before { login_as(finance_reviewer, scope: :user) }

      it 'returns a successful response' do
        purchase
        get audit_trail_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'as CCA technician' do
      before { login_as(technician, scope: :user) }

      it 'returns a successful response' do
        purchase
        get audit_trail_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'as system admin' do
      before { login_as(system_admin, scope: :user) }

      it 'returns a successful response' do
        purchase
        get audit_trail_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'as student' do
      before { login_as(student, scope: :user) }

      it 'denies access' do
        get audit_trail_path
        expect(response).to redirect_to(root_path).or have_http_status(:forbidden)
      end
    end

    context 'as academic lead' do
      let(:academic_lead) { create(:user, user_type: UserType::ACADEMIC) }
      let(:team_role_lead) do
        TeamRole.find_or_create_by!(role_name: RoleTypeAcademic::ACADEMIC_LEAD,
                                    role_type: RoleTypeAcademic::ACADEMIC_LEAD)
      end

      before do
        AcademicAccess.create!(user: academic_lead, cca: cca, team_role: team_role_lead, assigned_by: academic_lead)
        login_as(academic_lead, scope: :user)
      end

      it 'denies access' do
        get audit_trail_path
        expect(response).to redirect_to(root_path).or have_http_status(:forbidden)
      end
    end

    # ================================================================
    # Content display
    # ================================================================
    context 'displaying audit entries' do
      before { login_as(safety_reviewer, scope: :user) }

      it 'shows approval actions in the results' do
        purchase
        get audit_trail_path
        expect(response.body).to include('Engine parts')
      end

      it 'shows the reviewer name' do
        purchase
        get audit_trail_path
        expect(response.body).to include(safety_reviewer.full_name)
      end

      it 'shows the CCA name' do
        purchase
        get audit_trail_path
        expect(response.body).to include(cca.title)
      end

      it 'shows comment text' do
        purchase
        get audit_trail_path
        expect(response.body).to include('Safety checks passed')
      end

      it 'shows empty state when no entries exist' do
        get audit_trail_path
        expect(response.body).to include('No audit trail entries found')
      end
    end

    # ================================================================
    # Filtering
    # ================================================================
    context 'filtering' do
      before { login_as(safety_reviewer, scope: :user) }

      it 'filters by CCA' do
        purchase
        get audit_trail_path, params: { q: { cca: cca.title } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(cca.title)
      end

      it 'filters out non-matching CCA' do
        purchase
        get audit_trail_path, params: { q: { cca: other_cca.title } }
        expect(response).to have_http_status(:ok)
        expect(response.body).not_to include('Engine parts')
      end

      it 'filters by search term matching purchase description' do
        purchase
        get audit_trail_path, params: { q: { search: 'Engine' } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Engine parts')
      end

      it 'filters by search term matching actor name' do
        purchase
        get audit_trail_path, params: { q: { search: safety_reviewer.full_name } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(safety_reviewer.full_name)
      end

      it 'returns no results for non-matching search' do
        purchase
        get audit_trail_path, params: { q: { search: 'xyznonexistent' } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('No audit trail entries found')
      end

      it 'filters by approval_action type' do
        purchase
        get audit_trail_path, params: { q: { action_type: 'approval_action' } }
        expect(response).to have_http_status(:ok)
      end

      it 'filters by field_change type' do
        purchase
        get audit_trail_path, params: { q: { action_type: 'field_change' } }
        expect(response).to have_http_status(:ok)
      end

      it 'filters by item_change type' do
        purchase
        get audit_trail_path, params: { q: { action_type: 'item_change' } }
        expect(response).to have_http_status(:ok)
      end

      it 'combines CCA and action type filters' do
        purchase
        get audit_trail_path, params: { q: { cca: cca.title, action_type: 'approval_action' } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(cca.title)
      end

      it 'combines search and CCA filters' do
        purchase
        get audit_trail_path, params: { q: { search: 'Engine', cca: cca.title } }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Engine parts')
      end
    end

    # ================================================================
    # Multiple entry types
    # ================================================================
    context 'with declined purchase' do
      before { login_as(safety_reviewer, scope: :user) }

      it 'shows decline action in audit trail' do
        p = Purchase.create!(
          requestor: student, cca: cca, supplier: supplier,
          budget: budget, brief_description: 'Rejected order', purpose: 'Test'
        )
        p.submit!(user: student)
        p.transition_to!(
          next_stage: nil,
          reviewer: safety_reviewer,
          action: ReviewerAction::DECLINE,
          comment: 'Not compliant'
        )

        get audit_trail_path
        expect(response.body).to include('Rejected order')
        expect(response.body).to include('Not compliant')
      end
    end

    context 'with request more info action' do
      before { login_as(safety_reviewer, scope: :user) }

      it 'shows request more info in audit trail' do
        p = Purchase.create!(
          requestor: student, cca: cca, supplier: supplier,
          budget: budget, brief_description: 'Info needed order', purpose: 'Test'
        )
        p.submit!(user: student)
        p.transition_to!(
          next_stage: nil,
          reviewer: safety_reviewer,
          action: ReviewerAction::REQUEST_MORE_INFO,
          comment: 'Need supplier quote'
        )

        get audit_trail_path
        expect(response.body).to include('Need supplier quote')
      end
    end

    # ================================================================
    # Pagination
    # ================================================================
    context 'pagination' do
      before { login_as(safety_reviewer, scope: :user) }

      it 'handles page parameter' do
        purchase
        get audit_trail_path, params: { page: 1 }
        expect(response).to have_http_status(:ok)
      end

      it 'handles out-of-range page gracefully' do
        purchase
        get audit_trail_path, params: { page: 999 }
        expect(response).to have_http_status(:ok)
      end

      it 'handles negative page gracefully' do
        purchase
        get audit_trail_path, params: { page: -1 }
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
