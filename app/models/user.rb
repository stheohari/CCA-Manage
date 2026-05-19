# frozen_string_literal: true
# Central user entity. All users authenticate via university SSO (MUSE/epiCAS).
# Passwords are not stored, authentication is handled by the university.
# User details (name, email) are populated from LDAP on first login.
#
# Users access the system through two role mechanisms:
# - AcademicAccess: links a user to a CCA with a team role (student, lead, etc.)
# - StaffAccess: grants MEE staff permissions (safety, finance, admin, etc.)
#
# See T05Permissions concern for role-checking methods.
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

  # Audit callbacks
  after_create_commit :log_created
  after_update_commit :log_updated

  # --- Associations ---
  has_many :staff_accesses, dependent: :restrict_with_error
  has_many :academic_accesses, dependent: :restrict_with_error
  has_many :active_academic_accesses, -> { where(revoked_at: nil) }, class_name: 'AcademicAccess'
  has_many :assigned_trainings, dependent: :restrict_with_error
  has_many :ccas, through: :active_academic_accesses
  has_many :team_roles, through: :academic_accesses
  has_many :training_modules, through: :assigned_trainings
  has_many :user_notifications, inverse_of: :receiver
  has_many :notifications, through: :user_notifications
  has_many :purchases, inverse_of: :requestor
  has_many :items, through: :purchases
  has_many :approval_steps, inverse_of: :reviewer

  # --- Callbacks ---
  before_validation :set_default_user_type, on: :create
  before_validation :normalise_username
  before_validation :set_uid_from_username

  # --- Validations ---
  validates :username, presence: true, uniqueness: true
  validates :email, presence: true
  validates :first_name, presence: true
  validates :surname, presence: true
  validates :user_type, presence: true, inclusion: { in: UserType.values }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  # for filtering to work properly
  has_many :active_staff_accesses, -> { where(revoked_at: nil) }, class_name: 'StaffAccess'

  ransacker :user_created_at_date, type: :date do
    Arel.sql('users.created_at::date')
  end

  ransacker :user_updated_at_date, type: :date do
    Arel.sql('users.updated_at::date')
  end

  ransacker :user_discarded_at_date, type: :date do
    Arel.sql('users.discarded_at::date')
  end

  # allows easy search of full name
  ransacker :full_name do |parent|
    Arel.sql("CONCAT_WS(
      '',
      #{parent.table_name}.first_name,
      #{parent.table_name}.surname)"
    )
  end

  # Soft deletes the user by stamping discarded_at rather than removing
  # the row, so the audit trail stays intact. Checks for active
  # dependents first (CCA access, staff access, and so on) and raises if
  # any exist, so related records cannot be abandoned.
  def destroy
    raise_if_active_dependents!
    log_destroyed
    update_columns(discarded_at: Time.current)
  end

  # Same as #destroy. The form exists so callers expecting the
  # standard destroy! contract still work; both soft delete.
  def destroy!
    raise_if_active_dependents!
    log_destroyed
    update_columns(discarded_at: Time.current)
  end

  # A soft-deleted (discarded) user must not be able to authenticate.
  # epiCAS and Devise both honour active_for_authentication?, so this
  # closes both the MUSE/CAS path and the dev LDAP login path.
  def active_for_authentication?
    super && discarded_at.nil?
  end

  def inactive_message
    discarded_at.present? ? :account_deactivated : super
  end

  # LDAP password check, overriden so development mode skips the
  # university LDAP and accepts any password for any allowlisted dev
  # username. In production this falls through to the standard Devise
  # LDAP behaviour.
  #
  # @param password [String] the password the user typed
  # @return [Boolean] true if authentication succeeds
  # @note Development bypass only kicks in when Rails.env.development?
  def valid_ldap_authentication?(password)
    return true if Rails.env.development?

    super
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

    return unless user_type.nil?

    self.user_type = UserType::NONE
  end

  def uid
    super || username
  end

  # ---------------------------------------------------------------
  # Aliases required by epi_cas's get_ldap_info_from_database
  # (lib/epi_cas/ldap_info.rb:208-215). The gem reads LDAP-named
  # attributes directly off the User; our schema uses first_name /
  # surname, so we expose readers under the LDAP names. ou and
  # account_type are not stored locally; nil is acceptable to the
  # gem's downstream code.
  # ---------------------------------------------------------------
  def givenname
    first_name
  end

  def sn
    surname
  end

  def ou; end

  def account_type; end

  # Concatenates first_name and surname for display in tables and emails.
  #
  # @return [String] "Anna Pakhaliuk"
  def full_name
    "#{first_name} #{surname}".strip
  end

  # Compact name format used in dense tables (e.g. pending requests list).
  #
  # @return [String] "A. Pakhaliuk"
  def name_with_initial
    "#{first_name.first}. #{surname}"
  end

  # Searchable attributes of the users table
  def self.ransackable_attributes(_auth_object = nil)
    %w[first_name surname full_name username user_type user_created_at_date user_updated_at_date user_discarded_at_date]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[
      academic_accesses
      active_academic_accesses
      approval_steps
      assigned_trainings
      ccas
      notifications
      purchases
      active_staff_accesses
      staff_accesses
      team_roles
      training_modules
      user_notifications
    ]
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

  # --- LDAP User Lookup tools ---
  # Useful for finding users who exist within the wider MUSE system, but may not
  # have logged into our system yet.

  def self.ldap_user_exists?(identifier)
    !SheffieldLdapLookup::LdapFinder.new(identifier).lookup.nil?
  end

  def self.get_basic_ldap_user_info(identifier)
    user_info = SheffieldLdapLookup::LdapFinder.new(identifier).lookup
    return if user_info.nil?

    {
      username: user_info[:uid].join.downcase,
      first_name: user_info[:givenname].join,
      surname: user_info[:sn].join,
      display_name: user_info[:displayname].join,
      email: user_info[:mail].join.downcase,
    }
  end

  def self.get_ldap_user_account_type(identifier)
    user_info = SheffieldLdapLookup::LdapFinder.new(identifier).lookup
    return if user_info.nil?

    user_info[:employeetype][0]
  end

  # Create a new User from an LDAP/MUSE identifier (uid, email, or username).
  # If the user already exists in our DB, returns them as-is. If the LDAP
  # lookup fails, returns nil so the caller can flash an error.
  #
  # @param identifier [String] uid, username, or email from the lookup form
  # @param user_type [String] one of UserType::VALUES (e.g. STAFF, ACADEMIC)
  # @return [User, nil] the new or existing user, or nil if LDAP miss
  def self.create_new_user_from_ldap(identifier, user_type)
    # If the user is already in the system, just return them.
    return User.find_by(username: identifier.downcase) if User.exists?(username: identifier.downcase)
    return User.find_by(email: identifier.downcase) if User.exists?(email: identifier.downcase)

    ldap_info = SheffieldLdapLookup::LdapFinder.new(identifier).lookup
    return nil if ldap_info.nil?

    new_user = User.create(
      username: ldap_info[:uid].join.downcase,
      first_name: ldap_info[:givenname].join,
      surname: ldap_info[:sn].join,
      email: ldap_info[:mail].join.downcase,
      user_type: user_type,
    )
    new_user.save!
    new_user
  end

  private

  def raise_if_active_dependents!
    return unless staff_accesses.active.exists? ||
                  academic_accesses.active.exists? ||
                  assigned_trainings.active.exists?

    raise ActiveRecord::DeleteRestrictionError,
          'Cannot destroy user while staff_accesses, academic_accesses, or assigned_trainings are active'
  end

  def normalise_username
    self.username = username.downcase if username.present?
  end

  def set_uid_from_username
    self.uid ||= username if username.present?
  end

  def set_default_user_type
    self.user_type ||= UserType::ACADEMIC
  end

  def unread_notifications
    user_notifications.active.includes(:notification)
  end

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "User was created",
      actor_name: "System",
      actor_type: "SYSTEM",
      actor_id: nil,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {user: self.username}},
      effects: {user: self.id},
      data: {},
    )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "User was deleted",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "MEDIUM",
      associated: {primary: {user: self.username}},
      effects: {user: self.id},
      data: {},
      )
  end

  def log_updated
    return unless saved_change_to_user_type?
    old_type, new_type = saved_change_to_user_type
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "User's access type was changed",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "UPDATE",
      importance: "MEDIUM",
      associated: {primary: {user: self.username}},
      effects: {user: self.id},
      data: {user_type: {from: old_type, to: new_type}},
      )
  end


end
