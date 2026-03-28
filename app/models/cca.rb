# == Schema Information
#
# Table name: ccas
#
#  id                  :bigint           not null, primary key
#  description         :string           not null
#  discarded_at        :datetime
#  risk_assessment_url :string           not null
#  title               :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class Cca < ApplicationRecord
  has_many :purchases
  has_many :academic_accesses
  has_many :users, through: :academic_accesses
  has_many :budgets
  has_many :budget_data, through: :budgets


  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  def total_budget
    total = 0
    budgets.each do |b|
      budget_data = BudgetDatum.find(b.budget_data_id)
      total += budget_data.value
    end
    total
  end

end
