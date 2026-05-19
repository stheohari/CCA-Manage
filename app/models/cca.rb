# frozen_string_literal: true
# A Co-Curricular Activity — a student-led engineering project team.
# Each CCA has members (via AcademicAccess), budgets, and purchases.
# The risk_assessment_url links to the team's general risk assessment on Google Drive.
# Uses soft-delete (discarded_at).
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

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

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
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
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

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "CCA was created",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "CREATE",
      importance: "MEDIUM",
      associated: {primary: {cca: self.title}},
      effects: {cca: self.id },
      data: {},
      )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "CCA was deleted",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "HIGH",
      associated: {primary: {cca: self.title}},
      effects: {cca: self.id},
      data: {},
      )
  end

  def log_updated
    if saved_change_to_title?
      old_title, new_title = saved_change_to_title
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "CCA's name was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "MEDIUM",
        associated: {primary: {cca: old_title}},
        effects: {cca: self.id},
        data: {name: {from: old_title, to: new_title}},
        )
    end
    if saved_change_to_description?
      old_description, new_description = saved_change_to_description
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "CCA's description was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {cca: self.title}},
        effects: {cca: self.id},
        data: {description: {from: old_description, to: new_description}},
        )
    end
    if saved_change_to_risk_assessment_url?
      old_url, new_url = saved_change_to_risk_assessment_url
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "CCA's risk assessment was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {cca: self.title}},
        effects: {cca: self.id},
        data: {risk_assessment_url: {from: old_url, to: new_url}},
        )
    end
  end


end
