# == Schema Information
#
# Table name: purchases
#
#  id                  :bigint           not null, primary key
#  brief_description   :string           not null
#  purpose             :string           not null
#  risk_assessment_url :string
#  status              :string           default("draft"), not null
#  technical_file_url  :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  approval_step_id    :bigint
#  budget_id           :bigint           not null
#  cca_id              :bigint           not null
#  requestor_id        :bigint           not null
#  supplier_id         :bigint           not null
#
# Indexes
#
#  index_purchases_on_approval_step_id  (approval_step_id)
#  index_purchases_on_budget_id         (budget_id)
#  index_purchases_on_cca_id            (cca_id)
#  index_purchases_on_requestor_id      (requestor_id)
#  index_purchases_on_status            (status)
#  index_purchases_on_supplier_id       (supplier_id)
#
# Foreign Keys
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#
require 'rails_helper'

RSpec.describe Purchase, type: :model do
  pending "create a purchase" do
    cca = Cca.create!(
      title: "Test CCA",
      description: "A test CCA",
      risk_assessment_url: "",
      created_at: Time.current,
      updated_at: Time.current
    )

    user = User.create!(
      username: "aaa22bb",
      email: "example@sheffield.ac.uk",
      first_name: "Shaun",
      last_name: "Sheffield",
      user_type: "student",
      created_at: Time.current,
      updated_at: Time.current,
      current_sign_in_at: Time.current,
      last_sign_in_at: Time.current,
      sign_in_count: 2,
      uid: "crunkadunk",
      mail: ""
    )

    budget = Budget.create!(
      name: "Test Budget",
      cca_id: cca.id,
      created_at: Time.current,
      updated_at: Time.current
    )

    supplier = Supplier.create!(
      name: "Test Supplier",
      created_at: Time.current,
      updated_at: Time.current
    )

    approval_step = ApprovalStep.create!(
      name: "Test Approval Step",
      created_at: Time.current,
      updated_at: Time.current
    )

    purchase = Purchase.create!(
      brief_description: "Test Purchase",
      purpose: "Testing",
      risk_assessment_url: "http://example.com/risk_assessment",
      technical_file_url: "http://example.com/technical_file",
      cca_id: cca.id,
      requestor_id: user.id,
      budget_id: budget.id,
      supplier_id: supplier.id,
      approval_step_id: approval_step.id,
      created_at: Time.current,
      updated_at: Time.current
    )
    expect(Purchase.count).to eq(1)
  end

  it "" do

  end
end
