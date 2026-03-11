# == Schema Information
#
# Table name: assigned_trainings
#
#  completed_at   :datetime
#  invalidated_at :datetime
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  creator_id     :bigint
#  marker_id      :bigint
#  training_id    :bigint           not null, primary key
#  user_id        :bigint           not null, primary key
#
# Indexes
#
#  index_assigned_trainings_on_creator_id      (creator_id)
#  index_assigned_trainings_on_invalidated_at  (invalidated_at)
#  index_assigned_trainings_on_marker_id       (marker_id)
#  index_assigned_trainings_on_training_id     (training_id)
#  index_assigned_trainings_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (marker_id => users.id)
#  fk_rails_...  (training_id => training_modules.id)
#  fk_rails_...  (user_id => users.id)
#
require 'rails_helper'

RSpec.describe AssignedTraining, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
