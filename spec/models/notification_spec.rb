# frozen_string_literal: true

# == Schema Information
#
# Table name: notifications
#
#  id              :bigint           not null, primary key
#  cleared         :boolean          default(FALSE)
#  message         :string           not null
#  notifiable_type :string
#  priority        :string           default("medium"), not null
#  title           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  notifiable_id   :bigint
#
# Indexes
#
#  index_notifications_on_notifiable  (notifiable_type,notifiable_id)
#
require 'rails_helper'

RSpec.describe Notification do
  it 'creates a notification with a valid priority' do
    notification = described_class.create!(title: 'Test', message: 'Test message', priority: Priority::MEDIUM)
    expect(notification).to be_persisted
  end

  it 'has many user_notifications' do
    expect(described_class.reflect_on_association(:user_notifications).macro).to eq(:has_many)
  end

  describe 'three-tier priority' do
    it 'accepts high / medium / low' do
      %w[high medium low].each do |p|
        expect(described_class.new(title: 'T', message: 'M', priority: p)).to be_valid
      end
    end

    it 'rejects an unknown priority value' do
      n = described_class.new(title: 'T', message: 'M', priority: 'whatever')
      expect(n).not_to be_valid
      expect(n.errors[:priority]).to include('is not included in the list')
    end
  end
end
