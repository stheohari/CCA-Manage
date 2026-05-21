# == Schema Information
#
# Table name: audit_logs
#
#  id          :bigint           not null, primary key
#  action      :string
#  actor_name  :string
#  actor_type  :string
#  associated  :jsonb
#  data        :jsonb
#  description :text
#  effects     :jsonb
#  importance  :string
#  occurred_at :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  actor_id    :bigint
#
require 'rails_helper'

RSpec.describe AuditLog, type: :model do
  describe 'ransack scopes' do
    let!(:log_primary) { create(:audit_log, associated: { 'primary' => { 'cca' => 'CCA 1' } }) }
    let!(:log_secondary) { create(:audit_log, associated: { 'primary' => { 'supplier' => 'Supp 1' }, 'user' => 'User 1' }) }

    it 'filters correctly with with_primary_associated scope' do
      results = AuditLog.with_primary_associated('cca')
      expect(results).to include(log_primary)
      expect(results).not_to include(log_secondary)
    end

    it 'filters correctly with with_secondary_associated scope' do
      results = AuditLog.with_secondary_associated('user')
      expect(results).to include(log_secondary)
      expect(results).not_to include(log_primary)
    end
  end

  describe 'model integrations creating audit logs' do
    let(:requestor) { create(:user) }
    let(:cca) { create(:cca) }
    let(:budget) { create(:budget, cca: cca) }
    let(:supplier) { create(:supplier) }
    
    before do
      AcademicAccess.create!(user_id: requestor.id, cca_id: cca.id,
                             team_role_id: create(:team_role).id,
                             assigned_by_id: requestor.id)
    end

    describe 'Purchase model' do
      it 'creates an AuditLog when a purchase is created' do
        expect {
          create(:purchase, requestor: requestor, cca: cca, budget: budget, supplier: supplier, brief_description: 'New Drone')
        }.to change(AuditLog, :count).by_at_least(1)

        log = AuditLog.where(action: 'CREATE').order(created_at: :desc).first
        expect(log.description).to eq('Purchase was created')
        expect(log.associated['primary']['purchase']).to eq('New Drone')
      end

      it 'creates an AuditLog when a purchase description is updated' do
        purchase = create(:purchase, requestor: requestor, cca: cca, budget: budget, supplier: supplier, brief_description: 'New Drone')
        
        purchase.log_creator_id = requestor.id
        expect {
          purchase.update!(brief_description: 'Updated Drone')
        }.to change(AuditLog, :count).by_at_least(1)

        log = AuditLog.where(action: 'UPDATE').order(created_at: :desc).first
        expect(log.data['title']['from']).to eq('New Drone')
        expect(log.data['title']['to']).to eq('Updated Drone')
      end
    end

    describe 'Item model' do
      it 'creates an AuditLog when an item is created' do
        purchase = create(:purchase, requestor: requestor, cca: cca, budget: budget, supplier: supplier)
        
        expect {
          create(:item, purchase: purchase, description: 'Resistor Pack')
        }.to change(AuditLog, :count).by_at_least(1)

        log = AuditLog.where(action: 'CREATE').order(created_at: :desc).first
        expect(log.description).to eq('Item was created')
        expect(log.associated['primary']['item']).to eq('Resistor Pack')
      end

      it 'creates an AuditLog when an item quantity is updated' do
        purchase = create(:purchase, requestor: requestor, cca: cca, budget: budget, supplier: supplier)
        item = create(:item, purchase: purchase, quantity: 5)
        
        item.log_creator_id = requestor.id
        expect {
          item.update!(quantity: 10)
        }.to change(AuditLog, :count).by_at_least(1)

        log = AuditLog.where(action: 'UPDATE').order(created_at: :desc).first
        expect(log.data['quantity']['from'].to_s).to eq('5.0')
        expect(log.data['quantity']['to'].to_s).to eq('10.0')
      end
    end

    describe 'Supplier model' do
      it 'creates an AuditLog when a supplier is created' do
        expect {
          create(:supplier)
        }.to change(AuditLog, :count).by_at_least(1)
        log = AuditLog.where(action: 'CREATE', description: 'Supplier was created').order(created_at: :desc).first
        expect(log).not_to be_nil
        expect(log.associated['primary']['supplier']).to be_present
      end
    end

    describe 'CCA model' do
      it 'creates an AuditLog when a CCA is created' do
        expect {
          create(:cca, title: 'Summer Program 2026')
        }.to change(AuditLog, :count).by_at_least(1)
        log = AuditLog.where(action: 'CREATE', description: 'CCA was created').order(created_at: :desc).first
        expect(log).not_to be_nil
        expect(log.associated['primary']['cca']).to eq('Summer Program 2026')
      end
    end

    describe 'Budget model' do
      it 'creates an AuditLog when a budget is created' do
        expect {
          create(:budget, cca: cca, cost_code: 'COST-123')
        }.to change(AuditLog, :count).by_at_least(1)
        log = AuditLog.where(action: 'CREATE', description: 'Budget was created').order(created_at: :desc).first
        expect(log).not_to be_nil
      end
    end

    describe 'AcademicAccess model' do
      it 'creates an AuditLog when an academic access is created' do
        new_user = create(:user)
        new_cca = create(:cca)
        expect {
          AcademicAccess.create!(user_id: new_user.id, cca_id: new_cca.id, team_role_id: create(:team_role).id, assigned_by_id: requestor.id)
        }.to change(AuditLog, :count).by_at_least(1)
        # In academic_access.rb it might log "Academic assigned to CCA" or similar.
        log = AuditLog.where(action: 'CREATE').where("description LIKE '%Academic%'").order(created_at: :desc).first
        expect(log).not_to be_nil
      end
    end

    describe 'StaffAccess model' do
      it 'creates an AuditLog when a staff access is created' do
        expect {
          StaffAccess.create!(user_id: create(:user).id, role: RoleMee.values.first, assigned_by_id: requestor.id)
        }.to change(AuditLog, :count).by_at_least(1)
        log = AuditLog.where(action: 'CREATE', description: 'Staff member was assigned role').order(created_at: :desc).first
        expect(log).not_to be_nil
      end
    end

    describe 'ItemCategory model' do
      it 'creates an AuditLog when an item category is created' do
        purchase = create(:purchase, requestor: requestor, cca: cca, budget: budget, supplier: supplier)
        item = create(:item, purchase: purchase, log_creator_id: requestor.id)

        expect {
          ItemCategory.create!(item: item, category: Category.all.first, kind: 'predefined', log_creator_id: requestor.id)
        }.to change(AuditLog, :count).by_at_least(1)
        log = AuditLog.where(action: 'CREATE', description: 'Category was added').order(created_at: :desc).first
        expect(log).not_to be_nil
      end
    end

    describe 'ApprovalStep model' do
      it 'creates an AuditLog when an approval step is created' do
        purchase = create(:purchase, requestor: requestor, cca: cca, budget: budget, supplier: supplier)
        expect {
          create(:approval_step, purchase: purchase, reviewer: requestor, stage: Stage.values.first)
        }.to change(AuditLog, :count).by_at_least(1)
        log = AuditLog.where(action: 'CREATE').where("description LIKE 'Purchase advanced%'").order(created_at: :desc).first
        expect(log).not_to be_nil
      end
    end

    describe 'AssignedTraining model' do
      it 'creates an AuditLog when an assigned training is created' do
        expect {
          AssignedTraining.create!(user_id: requestor.id, training_id: create(:training_module).id, creator_id: requestor.id)
        }.to change(AuditLog, :count).by_at_least(1)
        log = AuditLog.where(action: 'CREATE', description: 'User was assigned training to complete').order(created_at: :desc).first
        expect(log).not_to be_nil
      end
    end
  end
end
