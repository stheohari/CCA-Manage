require 'rails_helper'

RSpec.describe 'Purchase state machine', type: :model do
  let(:user) { create(:user) }
  let(:reviewer) { create(:user, user_type: UserType::STAFF) }
  let(:cca) { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }

  let(:purchase) do
    Purchase.create!(
      brief_description: 'Test purchase',
      purpose: 'Testing',
      cca: cca,
      requestor: user,
      budget: budget,
      supplier: supplier
    )
  end

  describe '#submit!' do
    it 'creates the first approval step at requested stage' do
      expect do
        purchase.submit!(user: user)
      end.to change(ApprovalStep, :count).by(2)
      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
      expect(purchase.current_step).to be_pending
    end

    it 'raises if already submitted' do
      purchase.submit!(user: user)
      expect { purchase.submit!(user: user) }.to raise_error(RuntimeError, 'Purchase already submitted')
    end
  end

  describe '#transition_to!' do
    before { purchase.submit!(user: user) }

    it 'transitions from requested to safety review' do
      purchase.transition_to!(next_stage: Stage::MEE_SAFETY_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
      expect(purchase.current_step).to be_pending
    end

    it 'transitions from safety review to finance review' do
      purchase.transition_to!(next_stage: Stage::MEE_SAFETY_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
    end

    it 'transitions from finance review to order approved' do
      purchase.transition_to!(next_stage: Stage::MEE_SAFETY_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.current_stage).to eq(Stage::ORDER_APPROVED)
    end

    it 'transitions from order approved to order placed' do
      purchase.transition_to!(next_stage: Stage::MEE_SAFETY_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_PLACED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.current_stage).to eq(Stage::ORDER_PLACED)
    end

    it 'rejects invalid transitions' do
      expect {
        purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      }.to raise_error(RuntimeError, /Invalid transition/)
    end

    it 'records the reviewer action on the previous step' do
      purchase.transition_to!(next_stage: Stage::MEE_SAFETY_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      prev_step = purchase.approval_steps.order(:created_at).second
      expect(prev_step.reviewer_id).to eq(reviewer.id)
      expect(prev_step.reviewer_action).to eq(ReviewerAction::APPROVE)
    end

    it 'creates an audit trail of all steps' do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.approval_steps.count).to eq(3)
    end

    describe 'decline' do
      it 'records decline and does not create a new step' do
        step_count = purchase.approval_steps.count
        purchase.transition_to!(next_stage: nil, reviewer: reviewer, action: ReviewerAction::DECLINE, comment: 'Not suitable')
        expect(purchase.approval_steps.count).to eq(step_count)
        expect(purchase.current_step.reviewer_action).to eq(ReviewerAction::DECLINE)
        expect(purchase.current_step.comment).to eq('Not suitable')
      end
    end

    describe 'request more info' do
      it 'keeps the same stage' do
        purchase.transition_to!(next_stage: Stage::MEE_SAFETY_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
        current_stage_before = purchase.current_stage
        purchase.transition_to!(next_stage: nil, reviewer: reviewer, action: ReviewerAction::REQUEST_MORE_INFO, comment: 'Need details')
        expect(purchase.current_stage).to eq(current_stage_before)
      end
    end
  end

  describe '#withdraw!' do
    before { purchase.submit!(user: user) }

    it 'records withdrawal on current step' do
      purchase.withdraw!(user: user, comment: 'Changed my mind')
      expect(purchase.current_step.reviewer_action).to eq('withdraw')
      expect(purchase.current_step.comment).to eq('Changed my mind')
    end

    it 'cannot withdraw after order placed' do
      purchase.transition_to!(next_stage: Stage::MEE_SAFETY_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_PLACED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect { purchase.withdraw!(user: user) }.to raise_error(RuntimeError, 'Cannot withdraw')
    end
  end

  describe '#current_stage' do
    it 'returns nil when no step exists' do
      expect(purchase.current_stage).to be_nil
    end

    it 'returns the stage of the current step' do
      purchase.submit!(user: user)
      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
    end
  end

  describe '#terminal?' do
    before { purchase.submit!(user: user) }

    it 'returns false for pending purchase' do
      expect(purchase.terminal?).to be false
    end

    it 'returns true after decline' do
      purchase.transition_to!(next_stage: nil, reviewer: reviewer, action: ReviewerAction::DECLINE)
      expect(purchase.terminal?).to be true
    end
  end
end
