# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PurchasesHelper, type: :helper do
  let(:user) { create(:user) }
  let(:cca) { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }

  let(:purchase) do
    p = Purchase.create!(
      requestor: user, cca: cca, supplier: supplier,
      budget: budget, brief_description: 'Test parts', purpose: 'Build'
    )
    p.submit!(user: user)
    p
  end

  describe '#get_time_waiting' do
    it 'returns a formatted time string' do
      result = helper.get_time_waiting(purchase.created_at)
      expect(result).to be_a(String)
    end
  end

  describe '#get_total_cost' do
    it 'returns zero for purchase with no items' do
      result = helper.get_total_cost(purchase.items)
      expect(result).to eq(0)
    end

    it 'calculates total from items' do
      Item.create!(
        purchase: purchase, description: 'Part', product_code: 'P1',
        product_url: 'https://example.com', quantity: 2, unit_cost: 10.0,
        vat_included: true, is_original_purchase: true,
      )
      result = helper.get_total_cost(purchase.items)
      expect(result).to be > 0
    end
  end

  describe '#get_stage_info' do
    it 'returns an array for pending review stage' do
      result = helper.get_stage_info(purchase.current_step)
      expect(result).to be_an(Array)
      expect(result.length).to eq(3)
      expect(result[0]).to eq('pending')
    end

    it 'returns ordered info for completed purchase' do
      reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
      finance = create(:user, :finance_coordinator, user_type: UserType::STAFF)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance, action: ReviewerAction::APPROVE)
      purchase.mark_ordered!(user: reviewer)
      result = helper.get_stage_info(purchase.current_step)
      expect(result).to be_an(Array)
      expect(result[0]).to eq('ordered')
    end

    it 'returns declined info for declined purchase' do
      reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
      purchase.transition_to!(next_stage: nil, reviewer: reviewer, action: ReviewerAction::DECLINE, comment: 'No')
      result = helper.get_stage_info(purchase.current_step)
      expect(result[0]).to eq('declined')
    end

    it 'returns approved info for order approved stage' do
      reviewer = create(:user, :safety_coordinator, user_type: UserType::STAFF)
      finance = create(:user, :finance_coordinator, user_type: UserType::STAFF)
      purchase.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: reviewer, action: ReviewerAction::APPROVE)
      purchase.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: finance, action: ReviewerAction::APPROVE)
      result = helper.get_stage_info(purchase.current_step)
      expect(result[0]).to eq('approved')
    end
  end
end
