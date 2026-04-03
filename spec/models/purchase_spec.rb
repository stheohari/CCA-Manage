# frozen_string_literal: true

# == Schema Information
#
# Table name: purchases
#
#  id                        :bigint           not null, primary key
#  brief_description         :string           not null
#  purpose                   :string           not null
#  risk_assessment_url       :string
#  technical_file_url        :string
#  untrusted_supplier_reason :string
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  approval_step_id          :bigint
#  budget_id                 :bigint           not null
#  cca_id                    :bigint           not null
#  requestor_id              :bigint           not null
#  supplier_id               :bigint           not null
#
# Indexes
#
#  index_purchases_on_approval_step_id  (approval_step_id)
#  index_purchases_on_budget_id         (budget_id)
#  index_purchases_on_cca_id            (cca_id)
#  index_purchases_on_requestor_id      (requestor_id)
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

RSpec.describe Purchase do
  it 'creates a purchase' do
    user = create(:user, user_type: UserType::ACADEMIC)
    cca = create(:cca)
    supplier = create(:supplier)
    budget = create(:budget, cca: cca)

    described_class.create!(
      brief_description: 'Test Purchase',
      purpose: 'Testing',
      cca: cca,
      requestor: user,
      budget: budget,
      supplier: supplier
    )
    expect(described_class.count).to eq(1)
  end

  it 'belongs to a cca' do
    expect(described_class.reflect_on_association(:cca).macro).to eq(:belongs_to)
  end

  it 'belongs to a supplier' do
    expect(described_class.reflect_on_association(:supplier).macro).to eq(:belongs_to)
  end

  it 'belongs to a budget' do
    expect(described_class.reflect_on_association(:budget).macro).to eq(:belongs_to)
  end
end
