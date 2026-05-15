# == Schema Information
#
# Table name: audit_logs
#
#  id          :bigint           not null, primary key
#  action      :string
#  actor_name  :string
#  actor_type  :string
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
end
