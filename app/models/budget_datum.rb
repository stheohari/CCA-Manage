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

# A historical record of a budget's value at a point in time.
# Each time a budget total is updated, a new BudgetDatum is created
# rather than overwriting, providing a full audit trail.
# Records who made the change (changer_id) and why (comment).

class BudgetDatum < ApplicationRecord
  belongs_to :budget
  belongs_to :changer, class_name: 'User', foreign_key: :changer_id, optional: true

  validates :value, presence: true, numericality: true

  # Stable chronological order. Use .ordered.last to get the most recent
  # datum for a budget, matching Budget#current_value. The default
  # has_many order is unspecified, so callers should not rely on .last alone.
  scope :ordered, -> { order(:id) }
end
