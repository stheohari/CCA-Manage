# frozen_string_literal: true

# == Schema Information
#
# Table name: approval_steps
#
#  id              :bigint           not null, primary key
#  comment         :string
#  reviewer_action :string
#  stage           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  purchase_id     :bigint           not null
#  reviewer_id     :bigint
#
# Indexes
#
#  index_approval_steps_on_purchase_id      (purchase_id)
#  index_approval_steps_on_reviewer_action  (reviewer_action)
#  index_approval_steps_on_reviewer_id      (reviewer_id)
#  index_approval_steps_on_stage            (stage)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#  fk_rails_...  (reviewer_id => users.id)
#
require 'rails_helper'

RSpec.describe ApprovalStep do
  let(:purchase) { create(:purchase) }
  let(:reviewer) { create(:user, user_type: UserType::STAFF) }

  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build(:approval_step, purchase: purchase)).to be_valid
    end

    it 'requires stage' do
      step = build(:approval_step, purchase: purchase, stage: nil)
      expect(step).not_to be_valid
      expect(step.errors[:stage]).to include("can't be blank")
    end

    it 'rejects a stage outside the Stage enum' do
      step = build(:approval_step, purchase: purchase, stage: 'not_a_real_stage')
      expect(step).not_to be_valid
      expect(step.errors[:stage]).to include('is not included in the list')
    end

    it 'rejects a reviewer_action outside the ReviewerAction enum' do
      step = build(:approval_step, purchase: purchase, reviewer_action: 'fake')
      expect(step).not_to be_valid
      expect(step.errors[:reviewer_action]).to include('is not included in the list')
    end

    it 'allows reviewer_action to be nil' do
      step = build(:approval_step, purchase: purchase, reviewer_action: nil)
      expect(step).to be_valid
    end
  end

  describe 'associations' do
    it 'belongs to a purchase' do
      expect(described_class.reflect_on_association(:purchase).macro).to eq(:belongs_to)
    end

    it 'belongs optionally to a reviewer (class_name User)' do
      assoc = described_class.reflect_on_association(:reviewer)
      expect(assoc.macro).to eq(:belongs_to)
      expect(assoc.options[:optional]).to be true
      expect(assoc.options[:class_name]).to eq('User')
    end
  end

  describe 'scopes' do
    let!(:pending_step) do
      create(:approval_step, purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW, reviewer_action: nil)
    end
    let!(:approved_step) do
      create(:approval_step, purchase: purchase, stage: Stage::MEE_FINANCE_REVIEW,
                             reviewer: reviewer, reviewer_action: ReviewerAction::APPROVE)
    end
    let!(:declined_step) do
      create(:approval_step, purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
                             reviewer: reviewer, reviewer_action: ReviewerAction::DECLINE)
    end
    let!(:withdrawn_step) do
      create(:approval_step, purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW,
                             reviewer: reviewer, reviewer_action: ReviewerAction::WITHDRAW)
    end
    let!(:placed_step) do
      create(:approval_step, purchase: purchase, stage: Stage::ORDER_PLACED,
                             reviewer: reviewer, reviewer_action: ReviewerAction::APPROVE)
    end

    describe '.pending' do
      it 'returns steps with no reviewer_action' do
        expect(described_class.pending).to include(pending_step)
        expect(described_class.pending).not_to include(approved_step, declined_step)
      end
    end

    describe '.completed' do
      it 'returns steps with a reviewer_action set' do
        expect(described_class.completed).to include(approved_step, declined_step, withdrawn_step)
        expect(described_class.completed).not_to include(pending_step)
      end
    end

    describe '.terminal_action' do
      it 'returns only decline and withdraw actions' do
        expect(described_class.terminal_action).to include(declined_step, withdrawn_step)
        expect(described_class.terminal_action).not_to include(approved_step, pending_step)
      end
    end

    describe '.terminal_stage' do
      it 'returns only order_placed rows' do
        expect(described_class.terminal_stage).to include(placed_step)
        expect(described_class.terminal_stage).not_to include(approved_step, pending_step)
      end
    end

    describe '.reviewer_present' do
      it 'returns only steps with a reviewer_id set' do
        expect(described_class.reviewer_present).to include(approved_step, declined_step)
        expect(described_class.reviewer_present).not_to include(pending_step)
      end
    end
  end

  describe '#pending?' do
    it 'returns true when reviewer_action is nil' do
      expect(build(:approval_step, reviewer_action: nil).pending?).to be true
    end

    it 'returns false when reviewer_action is present' do
      expect(build(:approval_step, reviewer_action: ReviewerAction::APPROVE).pending?).to be false
    end
  end

  describe '#completed?' do
    it 'returns false when reviewer_action is nil' do
      expect(build(:approval_step, reviewer_action: nil).completed?).to be false
    end

    it 'returns true when reviewer_action is present' do
      expect(build(:approval_step, reviewer_action: ReviewerAction::APPROVE).completed?).to be true
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists stage, reviewer_action and computed_status' do
      expect(described_class.ransackable_attributes)
        .to match_array(%w[stage reviewer_action computed_status])
    end
  end
end
