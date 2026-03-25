# frozen_string_literal: true

# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string           not null
#  discarded_at        :datetime
#  risk_assessment_url :string           not null
#  title               :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
require 'rails_helper'

RSpec.describe Cca, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
