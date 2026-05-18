# frozen_string_literal: true

# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string           not null
#  discarded_at        :datetime
#  risk_assessment_url :string           not null
#  title               :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
require 'rails_helper'

RSpec.describe Cca do
  describe 'validations' do
    it 'is valid with factory attributes' do
      expect(build(:cca)).to be_valid
    end

    it 'requires a title' do
      cca = build(:cca, title: nil)
      expect(cca).not_to be_valid
      expect(cca.errors[:title]).to include("can't be blank")
    end

    it 'requires a description' do
      cca = build(:cca, description: nil)
      expect(cca).not_to be_valid
      expect(cca.errors[:description]).to include("can't be blank")
    end

    it 'requires a risk_assessment_url' do
      cca = build(:cca, risk_assessment_url: nil)
      expect(cca).not_to be_valid
      expect(cca.errors[:risk_assessment_url]).to include("can't be blank")
    end
  end

  describe 'associations' do
    it 'has many purchases' do
      expect(described_class.reflect_on_association(:purchases).macro).to eq(:has_many)
    end

    it 'has many academic_accesses' do
      expect(described_class.reflect_on_association(:academic_accesses).macro).to eq(:has_many)
    end

    it 'has many users through academic_accesses' do
      assoc = described_class.reflect_on_association(:users)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:through]).to eq(:academic_accesses)
    end

    it 'has many budgets' do
      expect(described_class.reflect_on_association(:budgets).macro).to eq(:has_many)
    end

    it 'has many budget_data through budgets' do
      assoc = described_class.reflect_on_association(:budget_data)
      expect(assoc.macro).to eq(:has_many)
      expect(assoc.options[:through]).to eq(:budgets)
    end
  end

  describe 'scopes' do
    let!(:active_cca)    { create(:cca) }
    let!(:discarded_cca) { create(:cca).tap(&:destroy) }

    it '.active returns only undiscarded records' do
      expect(described_class.active).to include(active_cca)
      expect(described_class.active).not_to include(discarded_cca)
    end

    it '.discarded returns only discarded records' do
      expect(described_class.discarded).to include(discarded_cca)
      expect(described_class.discarded).not_to include(active_cca)
    end
  end

  describe 'soft-delete' do
    it '#destroy sets discarded_at instead of removing the row' do
      cca = create(:cca)
      expect { cca.destroy }.not_to change(described_class.unscoped, :count)
      expect(cca.reload.discarded_at).to be_present
    end

    it '#destroy! sets discarded_at instead of removing the row' do
      cca = create(:cca)
      expect { cca.destroy! }.not_to change(described_class.unscoped, :count)
      expect(cca.reload.discarded_at).to be_present
    end
  end

  describe '.ransackable_attributes' do
    it 'whitelists relevant attributes' do
      expect(described_class.ransackable_attributes).to eq(%w[title description risk_assessment_url created_at updated_at total_members total_requests cca_created_at_date cca_updated_at_date cca_discarded_at_date])
    end
  end
end
