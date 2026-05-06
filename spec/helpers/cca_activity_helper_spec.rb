# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CcaActivityHelper, type: :helper do
  let(:cca) { create(:cca) }
  let(:other_cca) { create(:cca) }
  let(:user) { create(:user) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }
  let(:purchase) do
    Purchase.create!(
      brief_description: 'P', purpose: 'T',
      cca: cca, supplier: supplier, budget: budget, requestor: user
    )
  end

  before do
    allow(helper).to receive(:current_ability).and_return(Ability.new(user))
  end

  describe '#get_recent_activity_for_cca' do
    context 'when the CCA has no activity' do
      it 'returns an empty array' do
        expect(helper.get_recent_activity_for_cca(cca.id)).to eq([])
      end
    end

    context 'with mixed activity from purchases, approvals and item logs' do
      let!(:purchase_log) do
        PurchaseLog.create!(
          purchase: purchase, creator: user,
          field_changed: 'purpose', old_value: 'a', new_value: 'b'
        )
      end

      let!(:approval_step) do
        ApprovalStep.create!(
          purchase: purchase, stage: Stage::MEE_SAFETY_REVIEW
        )
      end

      let!(:item_log) do
        item = purchase.items.create!(
          description: 'Item', product_code: 'IC-1',
          product_url: 'https://example.com/i',
          quantity: 1, unit_cost: 5, vat_included: true, is_original_purchase: true
        )
        ItemLog.create!(
          item: item, creator: user,
          field_changed: 'description', old_value: 'old', new_value: 'new'
        )
      end

      it 'returns events from each source' do
        result = helper.get_recent_activity_for_cca(cca.id)
        expect(result).to include(purchase_log, approval_step, item_log)
      end

      it 'sorts most recent first' do
        result = helper.get_recent_activity_for_cca(cca.id)
        timestamps = result.map(&:created_at)
        expect(timestamps).to eq(timestamps.sort.reverse)
      end

      it 'limits to the requested num_rows' do
        result = helper.get_recent_activity_for_cca(cca.id, 1)
        expect(result.size).to eq(1)
      end

      it 'excludes activity from other CCAs' do
        other_purchase = Purchase.create!(
          brief_description: 'Other', purpose: 'Other',
          cca: other_cca, supplier: supplier,
          budget: create(:budget, cca: other_cca),
          requestor: user
        )
        other_log = PurchaseLog.create!(
          purchase: other_purchase, creator: user,
          field_changed: 'purpose', old_value: 'a', new_value: 'b'
        )
        result = helper.get_recent_activity_for_cca(cca.id)
        expect(result).not_to include(other_log)
      end
    end
  end
end
