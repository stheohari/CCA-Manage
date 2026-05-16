# == Schema Information
#
# Table name: audit_logs
#
#  id          :bigint           not null, primary key
#  action      :string
#  actor_name  :string
#  actor_type  :string
#  associated  :jsonb
#  data        :jsonb
#  description :text
#  effects     :jsonb
#  importance  :string
#  occurred_at :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  actor_id    :integer
#
class AuditLog < ApplicationRecord
  def self.ransackable_attributes(_auth_object = nil)
    %w[action occurred_at actor_name actor_type actor_id effects description data importance_order]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  ransacker :importance_order do
    Arel.sql(
      <<~SQL
        CASE importance
        WHEN 'LOW' THEN 1
        WHEN 'MEDIUM' THEN 2
        WHEN 'HIGH' THEN 3
        END
      SQL
    )
  end

end
