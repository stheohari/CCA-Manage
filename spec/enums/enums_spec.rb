# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Enums' do
  describe Stage do
    it 'has all expected values' do
      expect(Stage::VALUES).to include('requested', 'mee_safety_review', 'mee_finance_review',
                                       'order_approved', 'order_placed', 'unable_to_order')
    end

    it 'validates values' do
      expect(Stage.valid?('requested')).to be true
      expect(Stage.valid?('invalid')).to be false
    end

    it 'humanises all values' do
      Stage::VALUES.each do |value|
        expect(Stage.humanise(value)).to be_a(String)
      end
    end

    it 'raises on invalid humanise' do
      expect { Stage.humanise('invalid') }.to raise_error(ArgumentError)
    end

    it 'checks terminal states' do
      expect(Stage.terminal?('order_placed')).to be true
      expect(Stage.terminal?('requested')).to be false
    end
  end

  describe ReviewerAction do
    it 'has all expected values' do
      expect(ReviewerAction::VALUES).to include('approve', 'decline', 'request_more_info', 'send_to_previous_stage')
    end

    it 'validates values' do
      expect(ReviewerAction.valid?('approve')).to be true
      expect(ReviewerAction.valid?('invalid')).to be false
    end

    it 'humanises all values' do
      ReviewerAction::VALUES.each do |value|
        expect(ReviewerAction.humanise(value)).to be_a(String)
      end
    end

    it 'raises on invalid humanise' do
      expect { ReviewerAction.humanise('invalid') }.to raise_error(ArgumentError)
    end
  end

  describe Category do
    it 'has all expected values' do
      expect(Category::VALUES).to include('electrical', 'mechanical', 'chemical', 'software')
    end

    it 'validates values' do
      expect(Category.valid?('electrical')).to be true
      expect(Category.valid?('invalid')).to be false
    end

    it 'humanises all values' do
      Category::VALUES.each do |value|
        expect(Category.humanise(value)).to be_a(String)
      end
    end

    it 'sanitises custom categories' do
      expect(Category.humanise('custom_category_/.\'xyz)')).to eq('Custom Category Xyz')
    end
  end

  describe RoleMee do
    it 'has all expected values' do
      expect(RoleMee::VALUES).to include('finance_team', 'safety_team', 'admin_team',
                                         'finance_coordinator', 'safety_coordinator', 'read_only_reviewer')
    end

    it 'validates values' do
      expect(RoleMee.valid?('finance_team')).to be true
      expect(RoleMee.valid?('invalid')).to be false
    end

    it 'humanises all values' do
      RoleMee::VALUES.each do |value|
        expect(RoleMee.humanise(value)).to be_a(String)
      end
    end
  end

  describe RoleTypeAcademic do
    it 'has all expected values' do
      expect(RoleTypeAcademic::VALUES).to include('student', 'project_lead', 'finance_officer',
                                                   'academic_lead', 'safety_officer', 'custom')
    end

    it 'validates values' do
      expect(RoleTypeAcademic.valid?('student')).to be true
      expect(RoleTypeAcademic.valid?('invalid')).to be false
    end

    it 'humanises all values' do
      RoleTypeAcademic::VALUES.each do |value|
        expect(RoleTypeAcademic.humanise(value)).to be_a(String)
      end
    end
  end

  describe UserType do
    it 'has all expected values' do
      expect(UserType::VALUES).to include('staff', 'academic', 'none')
    end

    it 'validates values' do
      expect(UserType.valid?('staff')).to be true
      expect(UserType.valid?('invalid')).to be false
    end

    it 'humanises all values' do
      UserType::VALUES.each do |value|
        expect(UserType.humanise(value)).to be_a(String)
      end
    end
  end

  describe FieldChangedPurchase do
    it 'has expected values' do
      expect(FieldChangedPurchase::VALUES).to include('supplier_id', 'budget_id', 'purpose')
    end

    it 'humanises all values' do
      FieldChangedPurchase::VALUES.each do |value|
        expect(FieldChangedPurchase.humanise(value)).to be_a(String)
      end
    end
  end

  describe FieldChangedSupplier do
    it 'has expected values' do
      expect(FieldChangedSupplier::VALUES).to include('supplier_name', 'supplier_code', 'trusted')
    end

    it 'humanises all values' do
      FieldChangedSupplier::VALUES.each do |value|
        expect(FieldChangedSupplier.humanise(value)).to be_a(String)
      end
    end
  end

  describe FieldChangedItem do
    it 'has expected values' do
      expect(FieldChangedItem::VALUES).to include('description', 'quantity', 'unit_cost')
    end

    it 'humanises all values' do
      FieldChangedItem::VALUES.each do |value|
        expect(FieldChangedItem.humanise(value)).to be_a(String)
      end
    end
  end
end
