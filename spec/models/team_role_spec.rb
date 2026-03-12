# == Schema Information
#
# Table name: team_roles
#
#  discarded_at :datetime
#  role_name    :string           not null, primary key
#  role_type    :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
require 'rails_helper'

RSpec.describe TeamRole, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
