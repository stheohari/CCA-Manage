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

RSpec.describe TrainingModule, type: :model do
  describe 'validations' do
    it 'requires a title' do
      tm = build(:training_module, title: nil)
      expect(tm).not_to be_valid
      expect(tm.errors[:title]).to include("can't be blank")
    end

    it 'requires a unique title among active records' do
      create(:training_module, title: 'Finance')
      duplicate = build(:training_module, title: 'Finance')
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:title]).to include('has already been taken')
    end

    it 'allows duplicate title if original is discarded' do
      create(:training_module, title: 'Finance', discarded_at: Time.current)
      duplicate = build(:training_module, title: 'Finance')
      expect(duplicate).to be_valid
    end
  end

  describe 'associations' do
    it 'has many assigned_trainings' do
      assoc = described_class.reflect_on_association(:assigned_trainings)
      expect(assoc.macro).to eq :has_many
    end
  end

  describe 'scopes' do
    let!(:active_module) { create(:training_module) }
    let!(:discarded_module) { create(:training_module, :discarded) }

    it '.active returns non-discarded records' do
      expect(TrainingModule.active).to include(active_module)
      expect(TrainingModule.active).not_to include(discarded_module)
    end

    it '.discarded returns discarded records' do
      expect(TrainingModule.discarded).to include(discarded_module)
      expect(TrainingModule.discarded).not_to include(active_module)
    end
  end

  describe '#destroy (soft delete)' do
    it 'sets discarded_at instead of deleting' do
      tm = create(:training_module)
      tm.destroy
      expect(tm.reload.discarded_at).to be_present
      expect(TrainingModule.unscoped.find(tm.id)).to be_present
    end
  end
end
