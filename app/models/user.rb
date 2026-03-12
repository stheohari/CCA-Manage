# == Schema Information
#
# Table name: users
#
#  id           :bigint           not null, primary key
#  discarded_at :datetime
#  email        :string
#  first_name   :string
#  surname      :string
#  user_type    :string
#  username     :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
class User < ApplicationRecord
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

end
