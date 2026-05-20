# frozen_string_literal: true

require 'rails_helper'

# Additional coverage for PurchasesHelper: get_recent_editor,
# timeline_stages_for, get_pending_request_info, and
# get_stage_info_for_pending. The existing purchases_helper_spec
# covers get_time_waiting, get_total_cost, and get_stage_info.

RSpec.describe PurchasesHelper, type: :helper do
  let(:requestor)    { create(:user, :student, user_type: UserType::ACADEMIC) }
  let(:current_user) { create(:user, :safety_coordinator, user_type: UserType::STAFF) }
  let(:cca)          { create(:cca) }
  let(:supplier)     { create(:supplier) }
  let(:budget)       { create(:budget, cca: cca) }

  let(:purchase) do
    p = Purchase.create!(
      requestor: requestor, cca: cca, supplier: supplier, budget: budget,
      brief_description: 'Test', purpose: 'Build'
    )
    p.submit!(user: requestor)
    p
  end

  before { allow(helper).to receive(:current_user).and_return(current_user) }

  describe '#get_recent_editor' do
    it 'returns "Unknown" when there is no recent activity at all' do
      bare = Purchase.create!(
        requestor: requestor, cca: cca, supplier: supplier, budget: budget,
        brief_description: 'No activity', purpose: 'untouched'
      )
      expect(helper.get_recent_editor(bare)).to eq('Unknown')
    end

    it 'returns the reviewer formatted as "(Staff)" when a non-current-user reviewer acted' do
      reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      label = helper.get_recent_editor(purchase.reload)
      expect(label).to include('(Staff)')
    end

    it 'returns "(You)" when the most recent reviewer is the current_user' do
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: current_user, action: ReviewerAction::APPROVE)
      label = helper.get_recent_editor(purchase.reload)
      expect(label).to include('(You)')
    end

    it 'returns "(Requestor)" when the most recent action is a purchase log by the requestor' do
      PurchaseLog.create!(
        purchase: purchase, field_changed: 'brief_description',
        old_value: 'a', new_value: 'b', creator_id: requestor.id
      )
      label = helper.get_recent_editor(purchase.reload)
      expect(label).to include('(Requestor)')
    end
  end

  describe '#timeline_stages_for' do
    it 'returns one entry per visible stage with name and status keys' do
      result = helper.timeline_stages_for(purchase.current_step)
      expect(result).to all(include(:name, :status))
    end

    it 'tags exactly one entry as :current and that entry is the current stage' do
      result = helper.timeline_stages_for(purchase.current_step)
      current = result.find { |r| r[:status] == :current }
      expect(current[:name]).to eq(Stage.humanise(purchase.current_step.stage))
    end

    it 'hides Unable to Order when the purchase is not in that stage' do
      result = helper.timeline_stages_for(purchase.current_step)
      expect(result.map { |r| r[:name] }).not_to include(Stage.humanise(Stage::UNABLE_TO_ORDER))
    end
  end

  describe '#get_pending_request_info' do
    let(:step) { purchase.current_step }
    let(:date) { purchase.created_at }

    it 'mentions "marked as needing changes" when awaiting_response is true' do
      expect(helper.get_pending_request_info(step, date, awaiting_response: true))
        .to include('marked as needing changes')
    end

    it 'mentions "currently awaiting review" for a pending early-stage step' do
      expect(helper.get_pending_request_info(step, date))
        .to include('currently awaiting review')
    end

    it 'mentions "waiting to be ordered" once at the order_approved stage' do
      finance = create(:user, :finance_coordinator, user_type: UserType::STAFF)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: current_user, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance, action: ReviewerAction::APPROVE)
      expect(helper.get_pending_request_info(purchase.current_step, date))
        .to include('waiting to be ordered')
    end

    it 'mentions "has been declined" once the step is declined' do
      purchase.transition_to!(next_stage: nil, reviewer: current_user, action: ReviewerAction::DECLINE, comment: 'No')
      expect(helper.get_pending_request_info(purchase.current_step, date))
        .to include('has been declined')
    end
  end

  describe '#get_stage_info_for_pending' do
    it 'returns the neutral Changes Required tuple when awaiting_response is true' do
      expect(helper.get_stage_info_for_pending(purchase.current_step, awaiting_response: true))
        .to eq(['neutral', 'Changes Required', 'exclamation-circle'])
    end

    it 'returns the informative Review Pending tuple at the safety stage' do
      result = helper.get_stage_info_for_pending(purchase.current_step)
      expect(result[0]).to eq('informative')
      expect(result[1]).to eq('Review Pending')
    end

    it 'returns the informative Purchase Pending tuple at order_approved' do
      finance = create(:user, :finance_coordinator, user_type: UserType::STAFF)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: current_user, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance, action: ReviewerAction::APPROVE)
      expect(helper.get_stage_info_for_pending(purchase.current_step)[1])
        .to eq('Purchase Pending')
    end

    it 'returns the negative Request Declined tuple after a decline' do
      purchase.transition_to!(next_stage: nil, reviewer: current_user, action: ReviewerAction::DECLINE, comment: 'No')
      expect(helper.get_stage_info_for_pending(purchase.current_step))
        .to eq(['negative', 'Request Declined', 'x-circle'])
    end
  end
end
