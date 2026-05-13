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

  describe '#declined?' do
    before { purchase.submit!(user: user) }

    it 'returns false for pending purchase' do
      expect(purchase.declined?).to be false
    end

    it 'returns true after decline' do
      purchase.transition_to!(next_stage: nil, reviewer: reviewer, action: ReviewerAction::DECLINE, comment: 'Rejected')
      expect(purchase.declined?).to be true
    end
  end

  describe '#withdrawn?' do
    before { purchase.submit!(user: user) }

    it 'returns false for pending purchase' do
      expect(purchase.withdrawn?).to be false
    end

    it 'returns true after withdrawal' do
      purchase.withdraw!(user: user, comment: 'No longer needed')
      expect(purchase.withdrawn?).to be true
    end
  end

  describe '#mark_ordered!' do
    before do
      purchase.submit!(user: user)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
    end

    it 'transitions to order placed' do
      purchase.mark_ordered!(user: reviewer)
      expect(purchase.current_stage).to eq(Stage::ORDER_PLACED)
    end

    it 'raises if not at order approved stage' do
      purchase.mark_ordered!(user: reviewer)
      expect { purchase.mark_ordered!(user: reviewer) }.to raise_error(RuntimeError, /Can only order approved/)
    end
  end

  describe '#mark_unable_to_order!' do
    before do
      purchase.submit!(user: user)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
    end

    it 'transitions to MEE_FINANCE_REVIEW' do
      purchase.mark_unable_to_order!(user: reviewer, comment: 'Out of stock')
      expect(purchase.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
    end

    it 'records the comment and unable_to_order action on the previous step' do
      purchase.mark_unable_to_order!(user: reviewer, comment: 'Out of stock')

      previous = purchase.approval_steps.where(stage: Stage::ORDER_APPROVED).last
      expect(previous.reviewer_action).to eq(ReviewerAction::UNABLE_TO_ORDER)
      expect(previous.comment).to eq('Out of stock')
    end

    it 'raises if not at order approved stage' do
      purchase_fresh = Purchase.create!(
        brief_description: 'Test', purpose: 'Testing', cca: cca,
        requestor: user, budget: budget, supplier: supplier
      )
      purchase_fresh.submit!(user: user)
      expect { purchase_fresh.mark_unable_to_order!(user: reviewer, comment: 'Test') }.to raise_error(RuntimeError)
    end
  end

  describe 'send_to_previous_stage' do
    before { purchase.submit!(user: user) }

    it 'finance reviewer can send back to safety' do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(
        next_stage: Stage::MEE_SAFETY_REVIEW,
        reviewer: reviewer,
        action: ReviewerAction::SEND_TO_PREVIOUS_STAGE,
        comment: 'Needs safety re-review'
      )
      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
    end
  end

  describe 'full happy path' do
    it 'goes from submission through to order placed' do
      purchase.submit!(user: user)
      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)

      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)

      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.current_stage).to eq(Stage::ORDER_APPROVED)

      purchase.mark_ordered!(user: reviewer)
      expect(purchase.current_stage).to eq(Stage::ORDER_PLACED)

      expect(purchase.approval_steps.count).to eq(5)
    end
  end

  describe 'request more info then re-approve' do
    before { purchase.submit!(user: user) }

    it 'stays at same stage then can proceed' do
      purchase.transition_to!(
        next_stage: nil,
        reviewer: reviewer,
        action: ReviewerAction::REQUEST_MORE_INFO,
        comment: 'Need supplier quote'
      )
      expect(purchase.current_stage).to eq(Stage::MEE_SAFETY_REVIEW)
      expect(purchase.current_step).to be_pending

      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      expect(purchase.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
    end
  end

  describe 'withdraw at different stages' do
    before { purchase.submit!(user: user) }

    it 'can withdraw at safety review' do
      purchase.withdraw!(user: user, comment: 'Changed mind')
      expect(purchase.withdrawn?).to be true
    end

    it 'can withdraw at finance review' do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.withdraw!(user: user, comment: 'Budget issue')
      expect(purchase.withdrawn?).to be true
    end

    it 'can withdraw at order approved' do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.withdraw!(user: user, comment: 'No longer needed')
      expect(purchase.withdrawn?).to be true
    end
  end

  describe '#withdraw! records the actor on Purchase, not on ApprovalStep' do
    let(:student)    { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca)        { create(:cca) }
    let(:supplier)   { create(:supplier) }
    let(:budget) do
      Budget.create_budget('700700', BudgetType::COST_CENTRE, cca.id, 1000, student.id, nil)
    end
    let(:purchase) do
      Purchase.create!(
        requestor: student, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'To withdraw', purpose: 'test'
      ).tap do |p|
        ApprovalStep.create!(purchase: p, stage: Stage::MEE_SAFETY_REVIEW)
        p.update!(approval_step_id: p.approval_steps.last.id)
      end
    end

    it 'sets withdrawn_by_id on the Purchase and leaves reviewer_id nil on the step' do
      purchase.withdraw!(user: student, comment: 'changed mind')

      expect(purchase.reload.withdrawn_by_id).to eq(student.id)
      expect(purchase.current_step.reload.reviewer_id).to be_nil
      expect(purchase.current_step.reviewer_action).to eq(ReviewerAction::WITHDRAW)
    end
  end

  describe '#withdraw! refuses to re-withdraw' do
    let(:student)  { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca)      { create(:cca) }
    let(:supplier) { create(:supplier) }
    let(:budget)   { Budget.create_budget('800801', BudgetType::COST_CENTRE, cca.id, 1000, student.id, nil) }
    let(:purchase) do
      Purchase.create!(
        requestor: student, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'To withdraw', purpose: 'test'
      ).tap do |p|
        ApprovalStep.create!(purchase: p, stage: Stage::MEE_SAFETY_REVIEW)
        p.update!(approval_step_id: p.approval_steps.last.id)
      end
    end

    it 'raises Already withdrawn on the second withdraw' do
      purchase.withdraw!(user: student, comment: 'first')
      expect { purchase.withdraw!(user: student, comment: 'second') }
        .to raise_error('Already withdrawn')
    end
  end

  describe '#mark_unable_to_order! uses UNABLE_TO_ORDER, not DECLINE' do
    let(:technician) do
      tech = create(:user, user_type: UserType::STAFF)
      StaffAccess.create!(user: tech, role: RoleMee::CCA_TECHNICIAN, assigned_by: tech)
      tech
    end
    let(:student)    { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca)        { create(:cca) }
    let(:supplier)   { create(:supplier) }
    let(:budget) do
      Budget.create_budget('700701', BudgetType::COST_CENTRE, cca.id, 1000, student.id, nil)
    end
    let(:approved_purchase) do
      Purchase.create!(
        requestor: student, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'Out of stock', purpose: 'test'
      ).tap do |p|
        step = ApprovalStep.create!(purchase: p, stage: Stage::ORDER_APPROVED)
        p.update!(approval_step_id: step.id)
      end
    end

    it 'writes reviewer_action = unable_to_order to the previous step, not decline' do
      approved_purchase.mark_unable_to_order!(user: technician, comment: 'supplier sold out')

      previous_step = approved_purchase.approval_steps.where(stage: Stage::ORDER_APPROVED).last
      expect(previous_step.reviewer_action).to eq(ReviewerAction::UNABLE_TO_ORDER)
      expect(previous_step.reviewer_action).not_to eq(ReviewerAction::DECLINE)
    end
  end

  describe 'Ability rules reject terminal purchases' do
    let(:student)  { create(:user, user_type: UserType::ACADEMIC) }
    let(:cca)      { create(:cca) }
    let(:supplier) { create(:supplier) }
    let(:budget)   { Budget.create_budget('800802', BudgetType::COST_CENTRE, cca.id, 1000, student.id, nil) }
    let(:team_role_student) do
      TeamRole.find_or_create_by!(role_name: 'Student', role_type: RoleTypeAcademic::STUDENT)
    end
    let(:withdrawn_purchase) do
      AcademicAccess.create!(user: student, cca: cca, team_role: team_role_student, assigned_by: student)
      p = Purchase.create!(
        requestor: student, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'Withdrawn one', purpose: 'test'
      )
      step = ApprovalStep.create!(purchase: p, stage: Stage::MEE_SAFETY_REVIEW)
      p.update!(approval_step_id: step.id)
      p.withdraw!(user: student, comment: 'gone')
      p.reload
    end

    it 'denies :update for a withdrawn purchase' do
      ability = Ability.new(student)
      expect(ability.can?(:update, withdrawn_purchase)).to be(false)
    end

    it 'denies :withdraw for a withdrawn purchase' do
      ability = Ability.new(student)
      expect(ability.can?(:withdraw, withdrawn_purchase)).to be(false)
    end
  end
end
