# == Schema Information
#
# Table name: budgets
#
#  id             :bigint           not null, primary key
#  budget_type    :string           not null
#  cost_code      :string           not null
#  discarded_at   :datetime
#  purpose        :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  budget_data_id :bigint
#  cca_id         :bigint           not null
#
# Indexes
#
#  index_budgets_on_budget_data_id  (budget_data_id)
#  index_budgets_on_cca_id          (cca_id)
#  index_budgets_on_cost_code       (cost_code) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (budget_data_id => budget_data.id)
#  fk_rails_...  (cca_id => ccas.id)
#
# frozen_string_literal: true

class Budget < ApplicationRecord
  belongs_to :cca
  has_many :budget_data
  has_many :purchases

  validates :cost_code, presence: true, uniqueness: true
  validates :budget_type, presence: true, inclusion: { in: BudgetType::VALUES }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  def update_budget(updated_budget_amount, changed_by_id, comment)
    BudgetDatum.create!(
      value: updated_budget_amount,
      comment: comment,
      budget_id: self.id,
      changer_id: changed_by_id
    )
  end

  def self.create_budget(cost_code, budget_type, cca_id, initial_budget_amount, created_by_id, purpose)
    new_budget = Budget.create!(
      cca_id: cca_id,
      budget_type: budget_type,
      purpose: purpose,
      cost_code: cost_code,
    )
    budget_data = BudgetDatum.create!(
      value: initial_budget_amount,
      comment: nil,
      budget_id: new_budget.id,
      changer_id: created_by_id
    )
    new_budget.update!(budget_data_id: budget_data.id)
    return new_budget
  end
end
