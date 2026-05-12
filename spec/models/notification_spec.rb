# frozen_string_literal: true

# == Schema Information
#
# Table name: notifications
#
#  id         :bigint           not null, primary key
#  cleared    :boolean          default(FALSE)
#  message    :string           not null
#  priority   :string           default("not_urgent"), not null
#  title      :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
require 'rails_helper'

RSpec.describe Notification do
  it 'creates a notification' do
    notification = described_class.create!(title: 'Test', message: 'Test message')
    expect(notification).to be_persisted
  end

  it 'has many user_notifications' do
    expect(described_class.reflect_on_association(:user_notifications).macro).to eq(:has_many)
  end
end
