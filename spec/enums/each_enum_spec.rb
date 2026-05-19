# frozen_string_literal: true

# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Enum classes' do
  ENUM_CLASSES = [
    Stage,
    ReviewerAction,
    RoleMee,
    RoleTypeAcademic,
    UserType,
    Category,
    Priority,
    BudgetType,
    FieldChangedItem,
    FieldChangedPurchase,
    FieldChangedSupplier
  ].freeze

  ENUM_CLASSES.each do |klass|
    describe klass do
      it 'defines a non-empty VALUES array' do
        expect(klass::VALUES).to be_an(Array)
        expect(klass::VALUES).not_to be_empty
      end

      it 'has all unique values' do
        expect(klass::VALUES.uniq).to eq(klass::VALUES)
      end

      describe '.valid?' do
        it 'returns true for every known value' do
          klass::VALUES.each do |v|
            expect(klass.valid?(v)).to be true
          end
        end

        it 'returns false for an unknown value' do
          expect(klass.valid?('not_a_real_value_xyz')).to be false
        end

        it 'returns false for nil' do
          expect(klass.valid?(nil)).to be false
        end
      end

      describe '.from_symbol' do
        it 'returns the string for a valid symbol' do
          symbol = klass::VALUES.first.to_sym
          expect(klass.from_symbol(symbol)).to eq(klass::VALUES.first)
        end

        it 'returns nil for an unknown symbol' do
          expect(klass.from_symbol(:not_a_real_thing_xyz)).to be_nil
        end
      end

      describe '.to_symbol' do
        it 'returns the symbol for a valid value' do
          expect(klass.to_symbol(klass::VALUES.first)).to eq(klass::VALUES.first.to_sym)
        end

        it 'returns nil for an unknown value' do
          expect(klass.to_symbol('not_a_real_thing_xyz')).to be_nil
        end
      end

      describe '.humanise' do
        it 'returns a non-empty string for every valid value' do
          klass::VALUES.each do |v|
            expect(klass.humanise(v)).to be_a(String)
            expect(klass.humanise(v)).not_to be_empty
          end
        end

        if klass == ENUM_CLASSES[5]
          it 'sanitises custom categories' do
            expect(klass.humanise('custom_category_/.\'xyz)')).to eq('Custom Category Xyz')
          end
        else
          it 'raises when given an unknown value' do
            expect { klass.humanise('not_a_real_thing_xyz') }.to raise_error(StandardError)
          end
        end
      end
    end
  end
end
