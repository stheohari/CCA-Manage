# frozen_string_literal: true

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
  has_many :memberships, dependent: :restrict_with_error
  has_many :active_members, -> { where(memberships: { revoked_at: nil }) },
           through: :memberships, source: :user
  has_many :purchases
  has_many :academic_accesses
  has_many :users, through: :academic_accesses
  has_many :budgets
  has_many :budget_data, through: :budgets

  validates :title, presence: true
  validates :description, presence: true
  validates :risk_assessment_url, presence: true

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # Searchable attributes of the items table
  def self.ransackable_attributes(_auth_object = nil)
    %w[title]
  end
end
