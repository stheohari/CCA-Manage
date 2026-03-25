# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                 :bigint           not null, primary key
#  current_sign_in_at :datetime
#  current_sign_in_ip :string
#  discarded_at       :datetime
#  email              :string           not null
#  first_name         :string           not null
#  last_sign_in_at    :datetime
#  last_sign_in_ip    :string
#  mail               :string
#  sign_in_count      :integer          default(0), not null
#  surname            :string           not null
#  uid                :string
#  user_type          :string           not null
#  username           :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
# Indexes
#
#  index_users_on_email     (email)
#  index_users_on_username  (username) UNIQUE
#
require 'rails_helper'

RSpec.describe User, type: :model do
  it 'makes sure the association between user and role works correctly' do
    cca = Cca.create!(
      title: 'CCA 1',
      description: 'This is a CCA',
      risk_assessment_url: 'does not matter'
    )
    user = User.create!(
      email: 'b@sheffield.ac.uk', first_name: 'Bob',
      surname: 'Smith', user_type: 'staff',
      username: 'aca24bs'
    )
    team_role = TeamRole.create!(
      role_name: 'Big boss',
      role_type: 'safety'
    )
    AcademicAccess.create!(
      assigned_by_id: user.id,
      cca_id: cca.id,
      team_role_id: team_role.id,
      user_id: user.id
    )
    expect(user.team_roles.length).to eq(1)
  end
end
