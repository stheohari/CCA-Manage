# frozen_string_literal: true

# == Schema Information
#
# Table name: academic_accesses
#
#  id             :bigint           not null, primary key
#  archived_at    :datetime
#  revoked_at     :datetime
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint           not null
#  cca_id         :bigint           not null
#  team_role_id   :bigint           not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_academic_accesses_on_archived_at     (archived_at)
#  index_academic_accesses_on_assigned_by_id  (assigned_by_id)
#  index_academic_accesses_on_cca_id          (cca_id)
#  index_academic_accesses_on_revoked_at      (revoked_at)
#  index_academic_accesses_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (team_role_id => team_roles.id) ON DELETE => nullify
#  fk_rails_...  (user_id => users.id)
#
FactoryBot.define do
  factory :academic_access do
    user
    cca
    role_name_id { 'member' }
  end
end
