# frozen_string_literal: true

# == Schema Information
#
# Table name: purchases
#
#  id                        :bigint           not null, primary key
#  brief_description         :string           not null
#  purpose                   :string           not null
#  risk_assessment_url       :string
#  technical_file_url        :string
#  untrusted_supplier_reason :string
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  approval_step_id          :bigint
#  budget_id                 :bigint           not null
#  cca_id                    :bigint           not null
#  requestor_id              :bigint           not null
#  supplier_id               :bigint           not null
#
# Indexes
#
#  index_purchases_on_approval_step_id  (approval_step_id)
#  index_purchases_on_budget_id         (budget_id)
#  index_purchases_on_cca_id            (cca_id)
#  index_purchases_on_requestor_id      (requestor_id)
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
  # T-05: Workflow states used by Ability for permission checks.
  STATUSES = %w[
    draft submitted safety_review finance_review
    more_info_required revised approved
    unable_to_order ordered declined withdrawn escalated
  ].freeze

  # Statuses where a student can still edit their request (REQ-20)
  def self.editable_statuses
    %w[draft submitted safety_review finance_review more_info_required revised]
  end

  # Statuses where a student can withdraw their request (REQ-21)
  def self.withdrawable_statuses
    %w[draft submitted safety_review finance_review more_info_required revised approved]
  end

  # Searchable attributes of the purchases table
  def self.ransackable_attributes(_auth_object = nil)
    %w[brief_description purpose status updated_at created_at]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(_auth_object = nil)
    %w[cca budget supplier requestor]
  end

  include LogChanges

  belongs_to :cca
  belongs_to :budget, optional: true
  belongs_to :supplier, optional: true
  belongs_to :requestor, class_name: 'User'

  has_many :approval_steps
  has_many :purchase_logs
  has_many :items
  has_many :item_logs
end
