# frozen_string_literal: true

# == Schema Information
#
# Table name: purchases
#
#  id                        :bigint           not null, primary key
#  brief_description         :string           not null
#  escalated_at              :datetime
#  escalation_reason         :string
#  priority_weighting        :integer          default(1), not null
#  purpose                   :string           not null
#  risk_assessment_url       :string
#  technical_file_url        :string
#  untrusted_supplier_reason :string
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  approval_step_id          :bigint
#  budget_id                 :bigint           not null
#  cca_id                    :bigint           not null
#  escalated_by_id           :bigint
#  previous_requestor_id     :bigint
#  requestor_id              :bigint           not null
#  supplier_id               :bigint           not null
#  withdrawn_by_id           :bigint
#
# Indexes
#
#  index_purchases_on_approval_step_id        (approval_step_id)
#  index_purchases_on_brief_description_trgm  (brief_description) USING gin
#  index_purchases_on_budget_id               (budget_id)
#  index_purchases_on_cca_id                  (cca_id)
#  index_purchases_on_escalated_by_id         (escalated_by_id)
#  index_purchases_on_previous_requestor_id   (previous_requestor_id)
#  index_purchases_on_priority_weighting      (priority_weighting)
#  index_purchases_on_requestor_id            (requestor_id)
#  index_purchases_on_supplier_id             (supplier_id)
#  index_purchases_on_withdrawn_by_id         (withdrawn_by_id)
#
# Foreign Keys
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (escalated_by_id => users.id)
#  fk_rails_...  (previous_requestor_id => users.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#  fk_rails_...  (withdrawn_by_id => users.id)
#
require 'rails_helper'

RSpec.describe Purchase do
  let(:user)     { create(:user) }
  let(:cca)      { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget)   { create(:budget, cca: cca) }

  def make_purchase(**overrides)
    described_class.create!({
      brief_description: 'Test purchase',
      purpose:           'Testing',
      cca:               cca,
      requestor:         user,
      budget:            budget,
      supplier:          supplier
    }.merge(overrides))
  end

  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build(:purchase)).to be_valid
    end

    it 'requires brief_description' do
      p = build(:purchase, brief_description: nil)
      expect(p).not_to be_valid
      expect(p.errors[:brief_description]).to include("can't be blank")
    end

    it 'requires purpose' do
      p = build(:purchase, purpose: nil)
      expect(p).not_to be_valid
      expect(p.errors[:purpose]).to include("can't be blank")
    end

    it 'requires a cca (not optional)' do
      p = build(:purchase, cca: nil)
      expect(p).not_to be_valid
    end

    it 'requires a requestor (not optional)' do
      p = build(:purchase, requestor: nil)
      expect(p).not_to be_valid
    end

    it 'allows budget to be nil (optional)' do
      expect(build(:purchase, budget: nil)).to be_valid
    end

    it 'allows supplier to be nil (optional)' do
      expect(build(:purchase, supplier: nil)).to be_valid
    end
  end

  describe 'associations' do
    it 'belongs to a cca' do
      expect(described_class.reflect_on_association(:cca).macro).to eq(:belongs_to)
    end

    it 'belongs optionally to a budget' do
      assoc = described_class.reflect_on_association(:budget)
      expect(assoc.macro).to eq(:belongs_to)
      expect(assoc.options[:optional]).to be true
    end

    it 'belongs optionally to a supplier' do
      assoc = described_class.reflect_on_association(:supplier)
      expect(assoc.macro).to eq(:belongs_to)
      expect(assoc.options[:optional]).to be true
    end

    it 'belongs to a requestor (class_name User)' do
      assoc = described_class.reflect_on_association(:requestor)
      expect(assoc.macro).to eq(:belongs_to)
      expect(assoc.options[:class_name]).to eq('User')
    end

    it 'belongs optionally to current_step (class_name ApprovalStep, fk approval_step_id)' do
      assoc = described_class.reflect_on_association(:current_step)
      expect(assoc.macro).to eq(:belongs_to)
      expect(assoc.options[:class_name]).to eq('ApprovalStep')
      expect(assoc.options[:foreign_key]).to eq(:approval_step_id)
      expect(assoc.options[:optional]).to be true
    end

    it 'has many approval_steps (dependent: :destroy)' do
      assoc = described_class.reflect_on_association(:approval_steps)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:dependent]).to eq(:destroy)
    end

    it 'has many items (dependent: :destroy)' do
      assoc = described_class.reflect_on_association(:items)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:dependent]).to eq(:destroy)
    end

    it 'has many item_logs through items' do
      assoc = described_class.reflect_on_association(:item_logs)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:through]).to eq(:items)
    end

    it 'has many purchase_logs' do
      expect(described_class.reflect_on_association(:purchase_logs).macro).to eq(:has_many)
    end
  end

  describe '.editable_statuses (REQ-20)' do
    it 'includes requested, mee_safety_review and mee_finance_review' do
      expect(described_class.editable_statuses).to match_array([
        Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW
      ])
    end

    it 'does not include terminal or post-approval stages' do
      expect(described_class.editable_statuses).not_to include(
        Stage::ORDER_APPROVED, Stage::ORDER_PLACED, Stage::UNABLE_TO_ORDER
      )
    end
  end

  describe '.withdrawable_statuses (REQ-21)' do
    it 'includes all four pre-order-placed stages' do
      expect(described_class.withdrawable_statuses).to match_array([
        Stage::REQUESTED, Stage::MEE_SAFETY_REVIEW,
        Stage::MEE_FINANCE_REVIEW, Stage::ORDER_APPROVED
      ])
    end

    it 'does not include order_placed' do
      expect(described_class.withdrawable_statuses).not_to include(Stage::ORDER_PLACED)
    end
  end

  describe '#current_stage' do
    it 'returns nil when there is no current step' do
      expect(make_purchase.current_stage).to be_nil
    end

    it 'returns the stage of the current step after submission' do
      purchase = make_purchase
      purchase.submit!(user: user)
      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
    end
  end

  describe 'scope .open_or_recently_closed' do
    it 'includes purchases with a current step matching ApprovalStep.open_or_recently_closed' do
      bare_purchase = make_purchase
      submitted     = make_purchase(brief_description: 'Submitted')
      submitted.submit!(user: user)

      expect(described_class.open_or_recently_closed).to include(submitted)
      expect(described_class.open_or_recently_closed).not_to include(bare_purchase)
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists description, timestamps, cost and the priority weighting ransackers' do
      expect(described_class.ransackable_attributes)
        .to match_array(%w[brief_description updated_at created_at created_at_date total_cost priority_weighting])
    end
  end

  describe '.ransackable_associations' do
    it 'whitelists workflow-relevant associations' do
      expect(described_class.ransackable_associations)
        .to match_array(%w[cca active_items items budget supplier requestor current_step approval_steps])
    end
  end

  describe 'TRANSITIONS constant' do
    it 'defines valid transitions for every non-terminal stage' do
      expect(Purchase::TRANSITIONS[Stage::REQUESTED]).to include(Stage::MEE_SAFETY_REVIEW)
      expect(Purchase::TRANSITIONS[Stage::MEE_SAFETY_REVIEW]).to include(Stage::MEE_FINANCE_REVIEW)
      expect(Purchase::TRANSITIONS[Stage::MEE_FINANCE_REVIEW]).to include(Stage::ORDER_APPROVED)
      expect(Purchase::TRANSITIONS[Stage::ORDER_APPROVED]).to include(Stage::ORDER_PLACED,
                                                                      Stage::MEE_FINANCE_REVIEW)
    end

    it 'order_placed is terminal (no outgoing transitions)' do
      expect(Purchase::TRANSITIONS[Stage::ORDER_PLACED]).to eq([])
    end

    it 'unable_to_order can return to finance review' do
      expect(Purchase::TRANSITIONS[Stage::UNABLE_TO_ORDER]).to include(Stage::MEE_FINANCE_REVIEW)
    end
  end

  describe 'TERMINAL_ACTIONS' do
    it 'contains decline and withdraw' do
      expect(Purchase::TERMINAL_ACTIONS).to match_array(%w[decline withdraw])
    end
  end

  describe 'SAME_STAGE_ACTIONS' do
    it 'contains request_more_info' do
      expect(Purchase::SAME_STAGE_ACTIONS).to eq(%w[request_more_info])
    end
  end
end
