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

RSpec.describe Cca, type: :model do
  it 'creates a CCA' do
    cca = Cca.create!(title: 'Test CCA', description: 'A test', risk_assessment_url: 'http://example.com/risk.pdf')
    expect(cca).to be_persisted
  end

  it 'has many purchases' do
    expect(described_class.reflect_on_association(:purchases).macro).to eq(:has_many)
  end

  it 'has many academic_accesses' do
    expect(described_class.reflect_on_association(:academic_accesses).macro).to eq(:has_many)
  end

  it 'has many budgets' do
    expect(described_class.reflect_on_association(:budgets).macro).to eq(:has_many)
  end

  it 'has many users through academic_accesses' do
    expect(described_class.reflect_on_association(:users).macro).to eq(:has_many)
  end

  it 'soft deletes with discarded_at' do
    cca = create(:cca)
    cca.destroy
    expect(cca.reload.discarded_at).to be_present
  end

  it 'destroy! also soft deletes' do
    cca = create(:cca)
    cca.destroy!
    expect(cca.reload.discarded_at).to be_present
  end

  describe 'scopes' do
    it '.active returns non-discarded CCAs' do
      active = create(:cca)
      discarded = create(:cca)
      discarded.destroy
      expect(Cca.active).to include(active)
      expect(Cca.active).not_to include(discarded)
    end

    it '.discarded returns discarded CCAs' do
      cca = create(:cca)
      cca.destroy
      expect(Cca.discarded).to include(cca)
    end
  end

  describe '.ransackable_attributes' do
    it 'returns searchable attributes' do
      expect(Cca.ransackable_attributes).to include('title')
    end
  end
end
