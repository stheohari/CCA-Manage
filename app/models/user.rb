# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                 :bigint           not null, primary key
#  current_sign_in_at :datetime
#  current_sign_in_ip :string
#  email              :string
#  first_name         :string
#  last_sign_in_at    :datetime
#  last_sign_in_ip    :string
#  mail               :string
#  sign_in_count      :integer          default(0), not null
#  surname            :string
#  uid                :string
#  user_type          :string
#  username           :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
# Indexes
#
#  index_users_on_email  (email)
#
#  index_users_on_email                 (email)
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_username              (username)

# We need "uid" and "mail" keys for epiCAS to be able to authenticate, even if
# we don't then use them/rename them for our use
class User < ApplicationRecord
  include EpiCas::DeviseHelper
  # Overriding this method prevents us from getting all the default fields
  # that we don't want/need. This is significantly less clean than the provided
  # method in epiCAS, but we only need specific values
  def update_ldap_info(ldap_info)
    ldap_info.each do |key, value|
      if self.respond_to?(:"#{key}=") || %w[givenname sn].include?(key)
        case key
        when 'givenname'
          self.send :'first_name=', value
        when 'sn'
          self.send :'surname=', value
        else
          # type code here
          self.send :"#{key}=", value
        end
      end
    end
  end

  # Shortcut for getting a user's full name
  def full_name
    surname = sn.nil? ? '' : sn
    givenname.to_s + surname.to_s
  end
end
