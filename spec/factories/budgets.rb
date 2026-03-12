# == Schema Information
#
# Table name: budgets
#
#  id          :bigint           not null, primary key
#  budget_type :string
#  cost_code   :string
#  purpose     :string
#  removed_at  :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  cca_id      :bigint
#
# Indexes
#
#  index_budgets_on_cca_id      (cca_id)
#  index_budgets_on_cost_code   (cost_code) UNIQUE
#  index_budgets_on_removed_at  (removed_at)
#
# Foreign Keys
#
#  fk_rails_...  (cca_id => ccas.id)
#
FactoryBot.define do
  factory :budget do
    sequence(:cost_code) { |n| n.to_s.rjust(6, '0') }
    budget_type { 'cost_centre' }
    cca_id { association(:cca).id }
  end
end
