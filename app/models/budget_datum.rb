# frozen_string_literal: true

# == Schema Information
#
# Table name: budget_data
#
#  id         :bigint           not null, primary key
#  comment    :string
#  value      :decimal(, )      not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  budget_id  :bigint           not null
#  changer_id :bigint
#
# Indexes
#
#  index_budget_data_on_budget_id   (budget_id)
#  index_budget_data_on_changer_id  (changer_id)
#
# Foreign Keys
#
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (changer_id => users.id)
#
class BudgetDatum < ApplicationRecord
  belongs_to :budget
  belongs_to :changer, class_name: 'User', foreign_key: :changer_id, optional: true

  validates :value, presence: true, numericality: true
end
