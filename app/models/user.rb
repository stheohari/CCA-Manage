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

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # Overriding this method prevents us from getting all the default fields
  # that we don't want/need.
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

    # TODO: ensure that this is the correct way to do it
    # This sets to NONE by default
    if user_type.nil?
      self.user_type = UserType::NONE
    end

  end

  # This method allows us to log in as anybody when we're in the development
  # environment. VPN connection is still required, but password check is skipped
  def valid_ldap_authentication?(password)
    # do NOT remove the if condition - ensures that this doesn't work for
    # production environments
    return true if Rails.env.development?

    super
  end

  def full_name
    "#{first_name} #{surname}".strip
  end

  # --- Training queries (REQ-32, REQ-33) ---

  # Safety training is informational only (REQ-32)
  def safety_trained?
    training_completed?('Safety')
  end

  # Check whether the user has completed a specific training module by title
  def training_completed?(title)
    assigned_trainings
      .joins(:training_module)
      .where(training_modules: { title: title })
      .where.not(completed_at: nil)
      .where(assigned_trainings: { discarded_at: nil })
      .exists?
  end

  private

  def set_default_user_type
    self.user_type ||= UserType::ACADEMIC
  end
end
