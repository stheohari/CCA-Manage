# == Schema Information
#
# Table name: purchases
#
#  id                  :bigint           not null, primary key
#  brief_description   :string
#  purpose             :string
#  risk_assessment_url :string
#  status              :string           default("draft"), not null
#  technical_file_url  :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  approval_step_id    :bigint
#  budget_id           :bigint
#  cca_id              :bigint
#  requestor_id        :bigint
#  supplier_id         :bigint
#
# Indexes
#
#  index_purchases_on_approval_step_id  (approval_step_id)
#  index_purchases_on_budget_id         (budget_id)
#  index_purchases_on_cca_id            (cca_id)
#  index_purchases_on_requestor_id      (requestor_id)
#  index_purchases_on_status            (status)
#  index_purchases_on_supplier_id       (supplier_id)
#
# Foreign Keys
#
#  fk_rails_...  (approval_step_id => approval_steps.id)
#  fk_rails_...  (budget_id => budgets.id)
#  fk_rails_...  (cca_id => ccas.id)
#  fk_rails_...  (requestor_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#
class Purchase < ApplicationRecord
  include LogChanges

  belongs_to :cca
  belongs_to :budget
  belongs_to :requestor, class_name: 'User', foreign_key: :user_id

  has_one :supplier
  has_one :budget

  has_many :approval_steps
  has_many :purchase_logs
  has_many :items
  has_many :item_logs
end
