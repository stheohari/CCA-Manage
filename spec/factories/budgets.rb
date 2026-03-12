# == Schema Information
#
# Table name: budgets
#
#  id           :bigint           not null, primary key
#  budget_type  :string
#  cost_code    :string
#  discarded_at :datetime
#  purpose      :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  cca_id       :bigint
#
# Indexes
#
#  index_budgets_on_cca_id     (cca_id)
#  index_budgets_on_cost_code  (cost_code) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (cca_id => ccas.id)
#
FactoryBot.define do
  factory :budget do
    
  end
end
