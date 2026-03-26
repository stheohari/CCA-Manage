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
  it 'creates a CCA' do
    cca = described_class.create!(
      title: 'Test CCA', description: 'A test', risk_assessment_url: 'http://example.com/risk.pdf'
    )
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

  it 'soft deletes with discarded_at' do
    cca = create(:cca)
    cca.destroy
    expect(cca.reload.discarded_at).to be_present
  end
end
