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
#  index_users_on_email                 (email)
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_username              (username)

# User model. Builds on the ActiveRecord and Devise parent classes, with it
# providing methods to only import the values that we actually care about.
class User < ApplicationRecord
  include EpiCas::DeviseHelper
  include T05Permissions

  has_many :staff_accesses

  has_many :academic_accesses
  has_many :ccas, through: :academic_accesses
  has_many :team_roles, through: :academic_accesses

  has_many :assigned_trainings
  has_many :training_modules, through: :assigned_trainings

  has_many :user_notifications, inverse_of: :receiver
  has_many :notifications, through: :user_notifications

  has_many :purchases, inverse_of: :requestor

  has_many :approval_steps, inverse_of: :reviewer

  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)

  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end


  has_many :staff_accesses

  has_many :academic_accesses
  has_many :ccas, through: :academic_accesses

  has_many :assigned_trainings
  has_many :training_modules, through: :assigned_trainings

  has_many :user_notifications, inverse_of: :receiver
  has_many :notifications, through: :user_notifications

  has_many :purchases, inverse_of: :requestor

  has_many :approval_steps, inverse_of: :reviewer

  scope :active,  -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end

  # We need "uid" and "mail" keys for epiCAS to be able to authenticate, even if
  # we don't then use them/rename them for our use

  # Overriding this method prevents us from getting all the default fields
  # that we don't want/need. This is significantly less clean than the provided
  # method in epiCAS, but we only need specific values
  def update_ldap_info(ldap_info)
    ldap_info.each do |key, value|
      # Convert the key to a string, so that we can match it properly
      key = key.to_s

      # Check that the LDAP key corresponds to a database column, or, will be
      # renamed to a column in the database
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

  # Shortcut for getting a user's full name, rather than having to do the
  # concatenation every time
  def full_name
    "#{first_name} #{surname}"
  end
end
