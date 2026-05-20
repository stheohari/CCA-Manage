# frozen_string_literal: true

require 'rails_helper'

# Regression cover for the CCA Excel export. The existing data_export_spec
# exercises a bare CCA (no members/roles/purchases), so the Roles/Members/
# Purchases worksheet loops were never run
RSpec.describe 'CCA Excel export', type: :request do
  let(:exporter) { create(:user, :cca_technician, user_type: UserType::STAFF) }

  let(:cca) do
    Cca.create!(
      title: 'Robotics', description: 'Robotics CCA',
      risk_assessment_url: 'https://example.com/ra.pdf'
    )
  end

  let(:student_role) { TeamRole.find_or_create_by!(role_name: 'Student',  role_type: RoleTypeAcademic::STUDENT) }
  let(:custom_role)  { TeamRole.find_or_create_by!(role_name: 'Treasurer', role_type: RoleTypeAcademic::CUSTOM) }

  let(:lead) do
    u = create(:user, user_type: UserType::ACADEMIC)
    AcademicAccess.create!(user: u, cca: cca, team_role: custom_role, assigned_by_id: u.id)
    u
  end

  let(:member) do
    u = create(:user, user_type: UserType::ACADEMIC)
    AcademicAccess.create!(user: u, cca: cca, team_role: student_role, assigned_by_id: u.id)
    u
  end

  let(:budget) do
    Budget.create_budget(
      "EXP#{SecureRandom.hex(3)}", BudgetType::COST_CENTRE,
      cca.id, 5000.0, exporter.id, 'Export test budget'
    )
  end

  before do
    lead
    member
    # A normal submitted purchase with an item
    p1 = Purchase.create!(
      brief_description: 'Servo motors', purpose: 'Build',
      cca: cca, requestor: member, budget: budget,
      supplier: create(:supplier, trusted: true)
    )
    p1.items.create!(
      description: 'Servo', product_code: 'SV-1', product_url: 'https://example.com/sv',
      quantity: 4, unit_cost: 12.5, vat_included: true, is_original_purchase: true
    )
    login_as exporter, scope: :user
  end

  it 'exports a populated CCA to xlsx without erroring' do
    get cca_path(cca, format: :xlsx)

    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include('spreadsheetml.sheet')
    expect(response.headers['Content-Disposition']).to match(/attachment/)
    expect(response.headers['Content-Disposition']).to include('cca.xlsx')
    expect(response.body[0, 2]).to eq('PK') # valid .xlsx (zip) magic bytes
  end

  it 'denies a user without export permission' do
    logout(:user)
    login_as create(:user, user_type: UserType::ACADEMIC), scope: :user
    get cca_path(cca, format: :xlsx)
    expect(response).not_to have_http_status(:ok)
  end
end
