# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string
#  discarded_at        :datetime
#  risk_assessment_url :string
#  title               :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
require 'rails_helper'

RSpec.describe Cca, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
