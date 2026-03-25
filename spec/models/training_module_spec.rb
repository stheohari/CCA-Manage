# frozen_string_literal: true

# == Schema Information
#
# Table name: training_modules
#
#  id           :bigint           not null, primary key
#  description  :string           not null
#  discarded_at :datetime
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
require 'rails_helper'

RSpec.describe TrainingModule do
  it 'creates a training module' do
    tm = described_class.create!(title: 'Test', description: 'Test training')
    expect(tm).to be_persisted
  end

  it 'soft deletes with discarded_at' do
    tm = described_class.create!(title: 'Test', description: 'Test training')
    tm.destroy
    expect(tm.reload.discarded_at).to be_present
  end
end
