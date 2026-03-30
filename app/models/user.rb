# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                 :bigint           not null, primary key
#  current_sign_in_at :datetime
#  current_sign_in_ip :string
#  discarded_at       :datetime
#  email              :string           not null
#  first_name         :string           not null
#  last_sign_in_at    :datetime
#  last_sign_in_ip    :string
#  mail               :string
#  sign_in_count      :integer          default(0), not null
#  surname            :string           not null
#  uid                :string
#  user_type          :string           not null
#  username           :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
# Indexes
#
#  index_users_on_email     (email)
#  index_users_on_username  (username) UNIQUE
#
class User < ApplicationRecord
  include EpiCas::DeviseHelper
  include T05Permissions

  # --- Associations ---
  has_many :staff_accesses, dependent: :restrict_with_error
  has_many :academic_accesses, dependent: :restrict_with_error
  has_many :assigned_trainings, dependent: :restrict_with_error
  has_many :ccas, through: :academic_accesses
  has_many :team_roles, through: :academic_accesses
  has_many :training_modules, through: :assigned_trainings
  has_many :user_notifications, inverse_of: :receiver
  has_many :notifications, through: :user_notifications
  has_many :purchases, inverse_of: :requestor
  has_many :approval_steps, inverse_of: :reviewer

  # --- Callbacks ---
  before_validation :set_default_user_type, on: :create

  # --- Validations ---
  validates :username, presence: true, uniqueness: true
  validates :email, presence: true
  validates :first_name, presence: true
  validates :surname, presence: true
  validates :user_type, presence: true, inclusion: { in: UserType.values }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # --- User type ---
  def student?
    user_type == 'student'
  end

  # --- Training ---
  def finance_trained?
    assigned_trainings
      .joins('INNER JOIN training_modules ON training_modules.id = assigned_trainings.training_id')
      .where(training_modules: { title: 'Finance' })
      .where.not(completed_at: nil)
      .exists?(discarded_at: nil)
  end

  # --- Academic access ---
  def academic_lead?
    academic_accesses.exists?(revoked_at: nil, role_name_id: 'academic_lead')
  end

  def academic_coordinator?
    staff_accesses.exists?(revoked_at: nil, role: 'academic_coordinator')
  end

  def led_cca_ids
    academic_accesses.where(revoked_at: nil, role_name_id: 'academic_lead').pluck(:cca_id)
  end

  # --- Staff access ---
  def safety_coordinator?
    has_active_staff_role?('safety_coordinator')
  end

  def finance_coordinator?
    has_active_staff_role?('finance_coordinator')
  end

  def cca_technician?
    has_active_staff_role?('cca_technician')
  end

  def system_admin?
    has_active_staff_role?('system_admin')
  end

  def global_manager?
    has_active_staff_role?('global_manager')
  end

  def update_ldap_info(ldap_info)
    ldap_info.each do |key, value|
      key = key.to_s

      next unless respond_to?(:"#{key}=") || %w[givenname sn].include?(key)

      case key
      when 'givenname'
        send :'first_name=', value
      when 'sn'
        send :'surname=', value
      else
        send :"#{key}=", value
      end
    end
  end

  def full_name
    "#{first_name} #{surname}".strip
  end

  # --- Training queries (REQ-32, REQ-33) ---

  def safety_trained?
    training_completed?('Safety')
  end

  def training_completed?(title)
    assigned_trainings
      .joins(:training_module)
      .where(training_modules: { title: title })
      .where.not(completed_at: nil)
      .exists?(assigned_trainings: { discarded_at: nil })
  end

  private

  def has_active_staff_role?(role)
    staff_accesses.exists?(revoked_at: nil, role: role)
  end
end
