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
  # Removed as we're using epiCAS and MUSE accounts
  # :registerable, :recoverable

  def generate_attributes_from_ldap_info
    # self.first_name = self.givenname
    # self.surname = self.sn
    self.email = mail
    super
    save
  end

  def full_name
    surname = sn.nil? ? '' : sn
    givenname.to_s + surname.to_s
  end
end
