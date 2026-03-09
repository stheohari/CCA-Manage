# == Schema Information
#
# Table name: users
#
#  id           :bigint           not null, primary key
#  account_type :string
#  dn           :string
#  email        :string           default(""), not null
#  givenname    :string
#  mail         :string
#  ou           :string
#  sn           :string
#  uid          :string
#  username     :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_users_on_email     (email)
#  index_users_on_username  (username)
#
class User < ApplicationRecord
  include EpiCas::DeviseHelper
  # Removed as we're using epiCAS and MUSE accounts
  # :registerable, :recoverable
end
