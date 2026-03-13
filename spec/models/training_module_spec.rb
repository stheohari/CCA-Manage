# == Schema Information
#
# Table name: training_modules
#
#  id           :bigint           not null, primary key
#  description  :string
#  discarded_at :datetime
#  title        :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
require 'rails_helper'

RSpec.describe TrainingModule, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
