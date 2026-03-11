# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id         :bigint           not null, primary key
#  email      :string
#  first_name :string
#  surname    :string
#  user_type  :string
#  username   :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_users_on_email                 (email)
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_username              (username)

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
