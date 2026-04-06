# frozen_string_literal: true

require 'rails_helper'

RSpec.describe LogChanges, type: :model do
  let(:user) { create(:user) }
  let(:cca) { create(:cca) }
  let(:supplier) { create(:supplier) }
  let(:budget) { create(:budget, cca: cca) }

  describe 'Purchase log changes' do
    let(:purchase) do
      Purchase.create!(
        requestor: user, cca: cca, supplier: supplier,
        budget: budget, brief_description: 'Original', purpose: 'Testing'
      )
    end

    it 'creates a log when purpose is changed' do
      purchase.log_creator_id = user.id
      expect {
        purchase.update!(purpose: 'Updated purpose')
      }.to change(PurchaseLog, :count).by(1)

      log = PurchaseLog.last
      expect(log.field_changed).to eq('purpose')
      expect(log.old_value).to eq('Testing')
      expect(log.new_value).to eq('Updated purpose')
      expect(log.creator_id).to eq(user.id)
    end

    it 'creates a log when brief_description is changed' do
      purchase.log_creator_id = user.id
      expect {
        purchase.update!(brief_description: 'New description')
      }.to change(PurchaseLog, :count).by(1)
    end

    it 'does not log updated_at or created_at changes' do
      purchase.log_creator_id = user.id
      purchase.update!(purpose: 'Changed')
      logs = PurchaseLog.where(purchase: purchase)
      expect(logs.pluck(:field_changed)).not_to include('updated_at', 'created_at')
    end

    it 'does not log approval_step_id changes' do
      purchase.log_creator_id = user.id
      step = ApprovalStep.create!(purchase: purchase, stage: Stage::REQUESTED)
      purchase.update!(approval_step_id: step.id)
      logs = PurchaseLog.where(purchase: purchase)
      expect(logs.pluck(:field_changed)).not_to include('approval_step_id')
    end
  end

  describe 'Supplier log changes' do
    let(:supplier_to_edit) { Supplier.create!(supplier_name: 'Old Name', supplier_code: 'OLD1', trusted: true) }

    it 'creates a log when supplier name is changed' do
      supplier_to_edit.log_creator_id = user.id
      expect {
        supplier_to_edit.update!(supplier_name: 'New Name')
      }.to change(SupplierLog, :count).by(1)

      log = SupplierLog.last
      expect(log.field_changed).to eq('supplier_name')
      expect(log.old_value).to eq('Old Name')
      expect(log.new_value).to eq('New Name')
    end

    it 'creates a log when trusted status is changed' do
      supplier_to_edit.log_creator_id = user.id
      expect {
        supplier_to_edit.update!(trusted: false)
      }.to change(SupplierLog, :count).by(1)
    end
  end
end
