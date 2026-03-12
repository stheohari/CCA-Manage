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
class Budget < ApplicationRecord
  belongs_to :cca
  has_many :budget_data
  has_many :purchases

  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
