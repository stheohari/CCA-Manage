# frozen_string_literal: true

# == Schema Information
#
# Table name: training_modules
#
#  id           :bigint           not null, primary key
#  description  :string           not null
#  discarded_at :datetime
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
class TrainingModule < ApplicationRecord
  scope :active, -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    update_columns(discarded_at: Time.current)
  end

  def destroy!
    update_columns(discarded_at: Time.current)
  end
end
