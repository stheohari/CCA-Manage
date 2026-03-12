# == Schema Information
#
# Table name: academic_accesses
#
#  revoked_at     :datetime
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  assigned_by_id :bigint
#  cca_id         :bigint           not null, primary key
#  role_name_id   :string           not null, primary key
#  user_id        :bigint           not null, primary key
#
# Indexes
#
#  index_academic_accesses_on_assigned_by_id  (assigned_by_id)
#  index_academic_accesses_on_cca_id          (cca_id)
#  index_academic_accesses_on_revoked_at      (revoked_at)
#  index_academic_accesses_on_role_name_id    (role_name_id)
#  index_academic_accesses_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (assigned_by_id => users.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (role_name_id => team_roles.role_name)
#  fk_rails_...  (user_id => users.id)
#
FactoryBot.define do
  factory :academic_access do
    user_id { association(:user).id }
    cca_id { association(:cca).id }
    role_name_id { 'member' }
  end
end
