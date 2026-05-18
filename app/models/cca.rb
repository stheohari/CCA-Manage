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

# A Co-Curricular Activity — a student-led engineering project team.
# Each CCA has members (via AcademicAccess), budgets, and purchases.
# The risk_assessment_url links to the team's general risk assessment on Google Drive.
# Uses soft-delete (discarded_at).

class Cca < ApplicationRecord
  has_many :purchases
  has_many :academic_accesses
  has_many :users, through: :academic_accesses
  has_many :budgets
  has_many :budget_data, through: :budgets

  # Users with an active ACADEMIC_LEAD role on this CCA.
  # Used by REQ-23 escalation to find the right recipients.
  def academic_leads
    User.joins(academic_accesses: :team_role)
        .where(academic_accesses: { cca_id: id, revoked_at: nil })
        .where(team_roles: { role_type: RoleTypeAcademic::ACADEMIC_LEAD })
        .distinct
  end

  validates :title, presence: true
  validates :description, presence: true
  validates :risk_assessment_url, presence: true

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  ransacker :total_members, type: :integer do
    Arel.sql(<<-SQL.squish)
      (
        SELECT COUNT(*)
        FROM academic_accesses
        WHERE academic_accesses.cca_id = ccas.id
        AND academic_accesses.revoked_at IS NULL
      )
    SQL
  end

  ransacker :total_requests, type: :integer do
    Arel.sql(<<-SQL.squish)
      (
        SELECT COUNT(*)
        FROM purchases
        WHERE purchases.cca_id = ccas.id
      )
    SQL
  end

  ransacker :cca_created_at_date, type: :date do
    Arel.sql('ccas.created_at::date')
  end

  ransacker :cca_updated_at_date, type: :date do
    Arel.sql('ccas.updated_at::date')
  end

  ransacker :cca_discarded_at_date, type: :date do
    Arel.sql('ccas.discarded_at::date')
  end

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # Sum of every active budget's most recent BudgetDatum value.
  # Used on the CCA show page and dashboards as the headline figure.
  #
  # @return [Numeric] total allocated budget for this CCA, zero if none
  def total_budget
    total = 0
    budgets.active.each do |b|
      latest_data = b.budget_data.last
      total += latest_data.value if latest_data
    end
    total
  end

  # Searchable attributes of the items table
  def self.ransackable_attributes(_auth_object = nil)
    %w[title description risk_assessment_url created_at updated_at total_members total_requests cca_created_at_date cca_updated_at_date cca_discarded_at_date]

  end

  def self.ransackable_associations(_auth_object = nil)
    %w[purchases academic_accesses budgets]
  end

end
