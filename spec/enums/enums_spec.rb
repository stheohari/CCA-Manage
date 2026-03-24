require 'rails_helper'

RSpec.describe 'Enums' do
  describe Category do
    it 'has all values' do
      expect(Category.all).to include('electrical', 'mechanical', 'software', 'other')
    end

    it 'validates known values' do
      expect(Category.valid?('electrical')).to be true
      expect(Category.valid?('fake')).to be false
    end

    it 'converts from symbol' do
      expect(Category.from_symbol(:electrical)).to eq('electrical')
      expect(Category.from_symbol(:fake)).to be_nil
    end

    it 'converts to symbol' do
      expect(Category.to_symbol('electrical')).to eq(:electrical)
      expect(Category.to_symbol('fake')).to be_nil
    end

    it 'humanises all values' do
      Category.all.each do |value|
        expect(Category.humanise(value)).to be_a(String)
      end
    end
  end

  describe FieldChangedPurchase do
    it 'has all values' do
      expect(FieldChangedPurchase.values).to include('supplier_id', 'budget_id', 'purpose')
    end

    it 'validates known values' do
      expect(FieldChangedPurchase.valid?('supplier_id')).to be true
      expect(FieldChangedPurchase.valid?('fake')).to be false
    end

    it 'converts from symbol' do
      expect(FieldChangedPurchase.from_symbol(:supplier_id)).to eq('supplier_id')
      expect(FieldChangedPurchase.from_symbol(:fake)).to be_nil
    end

    it 'converts to symbol' do
      expect(FieldChangedPurchase.to_symbol('supplier_id')).to eq(:supplier_id)
      expect(FieldChangedPurchase.to_symbol('fake')).to be_nil
    end

    it 'humanises all values' do
      FieldChangedPurchase.values.each do |value|
        expect(FieldChangedPurchase.humanise(value)).to be_a(String)
      end
    end
  end

  describe ReviewerAction do
    it 'has all values' do
      expect(ReviewerAction.values).to include('approve', 'decline', 'request_more_info')
    end

    it 'validates known values' do
      expect(ReviewerAction.valid?('approve')).to be true
      expect(ReviewerAction.valid?('fake')).to be false
    end

    it 'converts from symbol' do
      expect(ReviewerAction.from_symbol(:approve)).to eq('approve')
      expect(ReviewerAction.from_symbol(:fake)).to be_nil
    end

    it 'converts to symbol' do
      expect(ReviewerAction.to_symbol('approve')).to eq(:approve)
      expect(ReviewerAction.to_symbol('fake')).to be_nil
    end

    it 'humanises all values' do
      ReviewerAction.values.each do |value|
        expect(ReviewerAction.humanise(value)).to be_a(String)
      end
    end
  end

  describe FieldChangedSupplier do
    it 'has all values' do
      expect(FieldChangedSupplier.values).to include('supplier_name', 'supplier_code', 'trusted')
    end

    it 'validates known values' do
      expect(FieldChangedSupplier.valid?('supplier_name')).to be true
      expect(FieldChangedSupplier.valid?('fake')).to be false
    end

    it 'converts from symbol' do
      expect(FieldChangedSupplier.from_symbol(:supplier_name)).to eq('supplier_name')
      expect(FieldChangedSupplier.from_symbol(:fake)).to be_nil
    end

    it 'converts to symbol' do
      expect(FieldChangedSupplier.to_symbol('supplier_name')).to eq(:supplier_name)
      expect(FieldChangedSupplier.to_symbol('fake')).to be_nil
    end

    it 'humanises all values' do
      FieldChangedSupplier.values.each do |value|
        expect(FieldChangedSupplier.humanise(value)).to be_a(String)
      end
    end
  end

  describe RoleMee do
    it 'has all values' do
      expect(RoleMee.values).to include(RoleMee::ADMIN_TEAM, RoleMee::SAFETY_COORDINATOR)
    end

    it 'validates known values' do
      expect(RoleMee.valid?(RoleMee::ADMIN_TEAM)).to be true
      expect(RoleMee.valid?('fake')).to be false
    end

    it 'humanises all values' do
      RoleMee.values.each do |value|
        expect(RoleMee.humanise(value)).to be_a(String)
      end
    end
  end

  describe RoleTypeAcademic do
    it 'has all values' do
      expect(RoleTypeAcademic.values).to include(RoleTypeAcademic::STUDENT, RoleTypeAcademic::ACADEMIC_LEAD)
    end

    it 'validates known values' do
      expect(RoleTypeAcademic.valid?(RoleTypeAcademic::STUDENT)).to be true
      expect(RoleTypeAcademic.valid?('fake')).to be false
    end

    it 'humanises all values' do
      RoleTypeAcademic.values.each do |value|
        expect(RoleTypeAcademic.humanise(value)).to be_a(String)
      end
    end
  end

  describe Stage do
    it 'has all values' do
      expect(Stage.values).to include(Stage::MEE_SAFETY_REVIEW, Stage::MEE_FINANCE_REVIEW)
    end

    it 'validates known values' do
      expect(Stage.valid?(Stage::MEE_SAFETY_REVIEW)).to be true
      expect(Stage.valid?('fake')).to be false
    end

    it 'humanises all values' do
      Stage.values.each do |value|
        expect(Stage.humanise(value)).to be_a(String)
      end
    end
  end

  describe UserType do
    it 'has all values' do
      expect(UserType.values).to include(UserType::ACADEMIC, UserType::STAFF, UserType::NONE)
    end

    it 'validates known values' do
      expect(UserType.valid?(UserType::ACADEMIC)).to be true
      expect(UserType.valid?('fake')).to be false
    end

    it 'humanises all values' do
      UserType.values.each do |value|
        expect(UserType.humanise(value)).to be_a(String)
      end
    end
  end

  describe BudgetType do
    it 'has constants defined' do
      expect(BudgetType::VALUES).to be_an(Array)
    end

    it 'validates known values' do
      expect(BudgetType.valid?(BudgetType::VALUES.first)).to be true
      expect(BudgetType.valid?('fake')).to be false
    end
  end
end
