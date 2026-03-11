# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  account_type           :string
#  current_sign_in_at     :datetime
#  current_sign_in_ip     :string
#  dn                     :string
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  givenname              :string
#  last_sign_in_at        :datetime
#  last_sign_in_ip        :string
#  mail                   :string
#  ou                     :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  sign_in_count          :integer          default(0), not null
#  sn                     :string
#  uid                    :string
#  username               :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_email                 (email)
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_username              (username)

# TODO: remove excess columns
#  we added a bunch when trying to get the
class User < ApplicationRecord
  include EpiCas::DeviseHelper
  # Overriding this method prevents us from getting all the default fields
  # that we don't want/need. This is significantly less clean than the provided
  # method in epiCAS, but we only need specific values
  def update_ldap_info(ldap_info)
    ldap_info.each do |key, value|
      next if (key in %w[uid mail givenname sn]) && respond_to?(:"#{key}=")

      # Sets the value of the key - stolen from the epiCAS source code
      self.send :"#{key}=", value
      case key
      when 'uid'
        self.send :'username=', value
      when 'mail'
        self.send :'email=', value
      when 'givenname'
        self.send :'first_name=', value
      when 'sn'
        self.send :'surname=', value
      end
    end
  end

  # Shortcut for getting a user's full name
  def full_name
    surname = sn.nil? ? '' : sn
    givenname.to_s + surname.to_s
  end
end
