# frozen_string_literal: true

# == Schema Information
#
# Table name: assigned_trainings
#
#  completed_at :datetime
#  discarded_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :bigint           not null
#  marker_id    :bigint
#  training_id  :bigint           not null, primary key
#  user_id      :bigint           not null, primary key
#
# Indexes
#
#  index_assigned_trainings_on_creator_id   (creator_id)
#  index_assigned_trainings_on_marker_id    (marker_id)
#  index_assigned_trainings_on_training_id  (training_id)
#  index_assigned_trainings_on_user_id      (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (marker_id => users.id)
#  fk_rails_...  (training_id => training_modules.id)
#  fk_rails_...  (user_id => users.id)
#
require 'rails_helper'

RSpec.describe AssignedTraining, type: :model do
  describe 'associations' do
    it 'belongs to a user' do
      assoc = described_class.reflect_on_association(:user)
      expect(assoc.macro).to eq :belongs_to
    end

    it 'belongs to a training_module' do
      assoc = described_class.reflect_on_association(:training_module)
      expect(assoc.macro).to eq :belongs_to
    end

    it 'optionally belongs to a creator' do
      assoc = described_class.reflect_on_association(:creator)
      expect(assoc.macro).to eq :belongs_to
      expect(assoc.options[:optional]).to be true
    end

    it 'optionally belongs to a marker' do
      assoc = described_class.reflect_on_association(:marker)
      expect(assoc.macro).to eq :belongs_to
      expect(assoc.options[:optional]).to be true
    end
  end

  describe 'scopes' do
    let(:user) { create(:user) }
    let(:tm1)  { create(:training_module) }
    let(:tm2)  { create(:training_module) }
    let!(:completed_training) { create(:assigned_training, :completed, user: user, training_module: tm1) }
    let!(:pending_training)   { create(:assigned_training, :pending, user: user, training_module: tm2) }

    it '.completed returns only completed trainings' do
      expect(AssignedTraining.completed).to include(completed_training)
      expect(AssignedTraining.completed).not_to include(pending_training)
    end

    it '.pending returns only pending trainings' do
      expect(AssignedTraining.pending).to include(pending_training)
      expect(AssignedTraining.pending).not_to include(completed_training)
    end
  end

  describe '#completed?' do
    it 'returns true when completed_at is set' do
      at = build(:assigned_training, completed_at: Time.current)
      expect(at.completed?).to be true
    end

    it 'returns false when completed_at is nil' do
      at = build(:assigned_training, completed_at: nil)
      expect(at.completed?).to be false
    end
  end

  describe '#mark_complete!' do
    it 'sets completed_at and marker' do
      user  = create(:user)
      tm    = create(:training_module)
      at    = create(:assigned_training, :pending, user: user, training_module: tm)
      marker = create(:user)
      at.mark_complete!(marked_by: marker)
      expect(at.reload.completed_at).to be_present
      expect(at.marker_id).to eq marker.id
    end
  end

  describe '#destroy (soft delete)' do
    it 'sets discarded_at instead of deleting' do
      user = create(:user)
      tm   = create(:training_module)
      at   = create(:assigned_training, :pending, user: user, training_module: tm)
      at.destroy
      expect(at.reload.discarded_at).to be_present
    end
  end
end
