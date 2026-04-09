# frozen_string_literal: true

# == Schema Information
#
# Table name: team_roles
#
#  id           :bigint           not null, primary key
#  discarded_at :datetime
#  role_name    :string           not null
#  role_type    :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
require 'rails_helper'

RSpec.describe TeamRole do
  it 'creates a team role' do
    role = described_class.create!(role_name: 'test_role', role_type: 'test_type')
    expect(role).to be_persisted
  end
end
