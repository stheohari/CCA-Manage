# frozen_string_literal: true

require 'rails_helper'

RSpec.describe NotificationService, type: :service do
  let(:alice) { create(:user, user_type: UserType::ACADEMIC) }
  let(:bob)   { create(:user, user_type: UserType::ACADEMIC) }

  describe '.send_to' do
    it 'creates a Notification and one UserNotification per recipient' do
      expect {
        described_class.send_to(users: [alice, bob], title: 'T', message: 'M', priority: Priority::MEDIUM)
      }.to change(Notification, :count).by(1)
       .and change(UserNotification, :count).by(2)
    end

    it 'rolls back the Notification when a UserNotification creation fails' do
      allow(UserNotification).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(UserNotification.new))

      expect {
        begin
          described_class.send_to(users: [alice], title: 'T', message: 'M', priority: Priority::MEDIUM)
        rescue ActiveRecord::RecordInvalid
        end
      }.not_to change(Notification, :count)
    end
  end
end