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
FactoryBot.define do
  factory :notification do
    title { 'Test notification' }
    message { 'Test message' }
  end
end
