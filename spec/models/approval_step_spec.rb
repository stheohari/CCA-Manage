# frozen_string_literal: true

# == Schema Information
#
# Table name: approval_steps
#
#  id              :bigint           not null, primary key
#  comment         :string
#  reviewer_action :string           not null
#  stage           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  purchase_id     :bigint           not null
#  reviewer_id     :bigint           not null
#
# Indexes
#
#  index_approval_steps_on_purchase_id      (purchase_id)
#  index_approval_steps_on_reviewer_action  (reviewer_action)
#  index_approval_steps_on_reviewer_id      (reviewer_id)
#  index_approval_steps_on_stage            (stage)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#  fk_rails_...  (reviewer_id => users.id)
#
require 'rails_helper'

RSpec.describe ApprovalStep do
  it 'belongs to a purchase' do
    expect(described_class.reflect_on_association(:purchase).macro).to eq(:belongs_to)
  end

  it 'belongs to a reviewer' do
    expect(described_class.reflect_on_association(:reviewer).macro).to eq(:belongs_to)
  end
end
